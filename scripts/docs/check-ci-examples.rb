# Only the examples in this governance repository are inputs.
require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"

root = File.expand_path("../../docs/golden-path", __dir__)
examples = File.join(root, "examples")
workflow = YAML.safe_load(File.read(File.join(examples, "canonical-ci.yml")))
# Psych's YAML 1.1 reader treats the unquoted key "on" as true.
events = workflow.fetch("on") { workflow.fetch(true) }
abort "unexpected canonical triggers" unless events == {
  "pull_request" => { "branches" => ["dev"] },
  "push" => { "branches" => ["dev", "main"] }
}
job = workflow.fetch("jobs").fetch("check")
steps = job.fetch("steps").select { |step| step["run"] == "just ci" }
abort "expected one unconditional canonical check" unless
  steps.size == 1 && !job.key?("if") && !job["continue-on-error"] &&
  !steps.first.key?("if") && !steps.first["continue-on-error"]

def rules(examples, file, refs)
  template = JSON.parse(File.read(File.join(examples, file)))
  abort "unsafe defaults in #{file}" unless
    template.fetch("target") == "branch" && template.fetch("enforcement") == "disabled" &&
    template.fetch("bypass_actors").empty? && template.fetch("conditions") == {
      "repository_name" => { "include" => ["replace-with-reviewed-repository"], "exclude" => [] },
      "ref_name" => { "include" => refs, "exclude" => [] }
    }
  template.fetch("rules")
end

history = rules(examples, "branch-history.json", %w[refs/heads/dev refs/heads/main])
abort "history protection changed" unless
  history.map { |rule| rule.fetch("type") }.sort == %w[deletion non_fast_forward required_linear_history]
promotion = rules(examples, "main-promotion.json", ["refs/heads/main"])
abort "promotion check must be separate from update permissions" unless
  promotion.size == 1 && promotion.first.fetch("type") == "required_status_checks"
checks = promotion.first.fetch("parameters").fetch("required_status_checks")
abort "wrong promotion check or issuer" unless
  checks == [{ "context" => "Promotion CI", "integration_id" => 15368 }] &&
  job.fetch("name").include?("'#{checks.first.fetch("context")}'")

# Check the published job bindings as well as the predicate itself.
suites = %w[docs web server]
verdict = YAML.safe_load(File.read(File.join(examples, "ci-verdict.yml"))).fetch("verdict")
step = verdict.fetch("steps").first
abort "verdict must run after all dependencies" unless
  verdict.fetch("name") == job.fetch("name") && verdict.fetch("if") == '${{ always() }}' &&
  verdict.fetch("needs") == ["quality"] + suites && !verdict["continue-on-error"] &&
  !step.key?("if") && !step["continue-on-error"]
bindings = { "QUALITY" => '${{ needs.quality.result }}' }
suites.each do |suite|
  bindings["#{suite.upcase}_SELECTED"] = "${{ needs.quality.outputs.#{suite} }}"
  bindings[suite.upcase] = "${{ needs.#{suite}.result }}"
end
abort "incorrect verdict inputs" unless step.fetch("env") == bindings

verify = lambda do |env, expected|
  passed = system(env, "/bin/bash", "-e", "-c", step.fetch("run"), unsetenv_others: true)
  abort "unexpected verdict for #{env}" unless passed == expected
end
success = { "QUALITY" => "success" }
suites.each { |name| success.merge!(name.upcase => "success", "#{name.upcase}_SELECTED" => "true") }
results = %w[success failure cancelled neutral skipped] + [""]
results.each { |result| verify.call(success.merge("QUALITY" => result), result == "success") }
suites.product(["true", "false", "", "unknown"], results).each do |name, selected, result|
  expected = (selected == "true" && result == "success") || (selected == "false" && result == "skipped")
  verify.call(success.merge("#{name.upcase}_SELECTED" => selected, name.upcase => result), expected)
end

# Feed the example selector's outputs into the actual verdict.
verify_selection = lambda do |source, expected, out, log, status|
  choices = out.lines.map { |line| line.chomp.split("=") }.to_h
  env = { "QUALITY" => "success" }
  suites.each do |name|
    needed = expected.include?(name)
    decision = needed ? "required" : "excluded"
    abort "wrong #{name} selection for #{source.inspect}: #{log}" unless
      status.success? && choices.fetch(name) == needed.to_s && log.include?("#{name} #{decision}")
    env["#{name.upcase}_SELECTED"] = choices[name]
    env[name.upcase] = needed ? "success" : "skipped"
  end
  verify.call(env, true)
  verify.call(env.merge("QUALITY" => "failure"), false)
end
select_checks = lambda do |changes, expected|
  result = Open3.capture3("python3", File.join(examples, "ci-impact.py"), stdin_data: changes)
  verify_selection.call(changes, expected, *result)
end
select_checks.call("server/contracts/api.json\0", %w[web server])
select_checks.call("shared/fixture.json\0", %w[web server])
select_checks.call("docs/embedded/help.md\0", %w[docs web])
["", "web/src/a\0docs/partial", "unknown\0", "docs/guides/build.sh\0", "mise.toml\0",
 ".github/workflows/ci.yml\0"].each do |input|
  select_checks.call(input, suites)
end

# The same web change can have a different scope on a PR and on dev.
range = job.fetch("steps").find { |s| s["name"] == "Verify the validation range" }
abort "range verification must be unconditional" if range.key?("if") || range["continue-on-error"]
abort "full suite must not depend on a change list" if
  job.fetch("steps").any? { |s| s["run"].to_s.match?(/\bgit diff\b|ci-changes/) }

# Run the optional fragments from the guide against the same verified endpoints.
selection = File.read(File.join(root, "reference-examples.md")).split("### Selecting affected products", 2).fetch(1)
diff = selection[/^```bash\n(.*?)^```/m, 1]
split_job = YAML.safe_load(selection[/^```yaml\n(.*?)^```/m, 1])
impact = split_job.fetch("steps").find { |s| s["id"] == "impact" }
Dir.mktmpdir do |temp|
  dir = File.join(temp, "repo")
  Dir.mkdir(dir)
  Dir.mkdir(File.join(temp, "scripts"))
  FileUtils.cp(File.join(examples, "ci-impact.py"), File.join(temp, "scripts"))
  env = { "HOME" => temp, "PATH" => ENV.fetch("PATH"), "GIT_CONFIG_NOSYSTEM" => "1",
          "GITHUB_STEP_SUMMARY" => File.join(temp, "summary"),
          "GITHUB_EVENT_NAME" => "push", "GITHUB_REF" => "refs/heads/dev" }
  git = lambda do |*args|
    out, error, status = Open3.capture3(env, "git", "-c", "user.name=Example", "-c", "user.email=ci@example.org",
                                       *args, chdir: dir, unsetenv_others: true)
    abort error unless status.success?
    out.strip
  end
  commit = lambda do |path|
    FileUtils.mkdir_p(File.dirname(File.join(dir, path)))
    File.write(File.join(dir, path), path)
    git.call("add", "-A")
    git.call("commit", "-qm", "example")
    git.call("rev-parse", "HEAD")
  end
  check_range = lambda do |sha, expected, overrides = {}|
    inputs = env.merge("GITHUB_SHA" => sha).merge(overrides)
    _, error, status = Open3.capture3(inputs, "/bin/bash", "-c", range.fetch("run"), chdir: dir, unsetenv_others: true)
    abort "unexpected range result for #{sha}: #{error}" unless status.success? == !expected.nil?
    next unless expected

    inputs.merge!("RUNNER_TEMP" => temp, "GITHUB_STEP_SUMMARY" => File::NULL, "GITHUB_OUTPUT" => "/dev/stdout")
    _, error, status = Open3.capture3(inputs, "/bin/bash", "-c", range.fetch("run") + diff,
                                     chdir: dir, unsetenv_others: true)
    abort "failed to compare #{sha}: #{error}" unless status.success?
    result = Open3.capture3(inputs, "/bin/bash", "-e", "-c", impact.fetch("run"), chdir: temp, unsetenv_others: true)
    verify_selection.call(sha, expected, *result)
  end

  git.call("init", "-q")
  base = commit.call("README.md")
  summary = File.join(temp, "summary")
  main = { "GITHUB_REF" => "refs/heads/main" }
  check_range.call(base, suites, main) # no parent or remote base
  abort "wrong main scope" unless File.read(summary) == "Full suite required on main for #{base}\n"
  check_range.call(base, nil) # missing remote main
  git.call("update-ref", "refs/remotes/origin/main", base)
  server = commit.call("server/src/main")
  check_range.call(base, nil, main) # even a full run must verify the checkout
  check_range.call(server, %w[server])
  prose = commit.call("docs/guides/intro.md")
  check_range.call(prose, %w[docs server])
  git.call("checkout", "-q", "--detach", server)
  web = commit.call("web/src/page.md")
  check_range.call(web, %w[web server])
  check_range.call(server, nil) # checkout does not match the event
  git.call("update-ref", "refs/remotes/origin/main", web)
  docs = commit.call("docs/guides/start.md")
  check_range.call(docs, %w[docs])
  abort "wrong promotion base" unless File.readlines(summary).last == "Range #{web}..#{docs}\n"
  git.call("update-ref", "refs/remotes/origin/main", base)
  check_range.call(docs, suites)
  abort "reused previous range" unless File.readlines(summary).last == "Range #{base}..#{docs}\n"
  git.call("mv", "web/src/page.md", "docs/guides/page.md")
  git.call("rm", "-q", "server/src/main")
  git.call("commit", "-qm", "move and delete")
  git.call("update-ref", "refs/remotes/origin/main", docs)
  check_range.call(git.call("rev-parse", "HEAD"), suites)

  git.call("checkout", "-q", "--detach", prose)
  check_range.call(prose, nil) # remote main is not an ancestor
  git.call("update-ref", "refs/remotes/origin/main", base)
  git.call("merge", "-q", "--no-edit", web)
  merged = git.call("rev-parse", "HEAD")
  pr = { "GITHUB_EVENT_NAME" => "pull_request", "GITHUB_REF" => "refs/pull/1/merge",
         "PR_BASE" => prose, "PR_HEAD" => web }
  check_range.call(merged, %w[web], pr)
  abort "wrong PR range" unless File.readlines(summary).last == "Range #{prose}..#{merged}\n"
  check_range.call(merged, nil, pr.merge("PR_BASE" => base))
  check_range.call(merged, nil, pr.merge("PR_HEAD" => server))
  check_range.call(merged, nil, pr.merge("PR_BASE" => web, "PR_HEAD" => prose))

  # Keep the event SHAs correct but hide one loose commit in this temporary repo.
  [[prose, pr], [web, pr], [merged, main]].each do |sha, event|
    object = File.join(dir, ".git", "objects", sha[0, 2], sha[2..-1])
    hidden = File.join(temp, "hidden-commit")
    File.rename(object, hidden)
    begin
      check_range.call(merged, nil, event)
    ensure
      File.rename(hidden, object)
    end
  end

  check_range.call(commit.call("docs/guides/later.md"), nil) # earlier merge in the promotion history

  # A later guide edit must not hide a shared contract's ignored gitlink.
  contract = "server/contracts/api"
  FileUtils.mkdir_p(File.join(dir, contract))
  File.write(File.join(dir, ".gitmodules"), %([submodule "api"]\npath = #{contract}\nignore = all\n))
  git.call("add", ".gitmodules")
  git.call("update-index", "--add", "--cacheinfo", "160000,#{base},#{contract}")
  git.call("commit", "-qm", "track shared contract")
  git.call("update-ref", "refs/remotes/origin/main", "HEAD")
  git.call("update-index", "--cacheinfo", "160000,#{server},#{contract}")
  git.call("commit", "-qm", "update contract pointer")
  updated = git.call("rev-parse", "HEAD")
  guide = commit.call("docs/guides/readme.md")
  check_range.call(guide, suites)
  git.call("update-ref", "refs/remotes/origin/main", updated)
  check_range.call(guide, %w[docs])
end
