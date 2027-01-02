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

# Assemble the guide's preparation variant from the same canonical workflow.
guide = File.read(File.join(root, "reference-examples.md"))
preparation, selection = guide.split("### Validate during promotion preparation", 2).fetch(1)
                              .split("### Selecting affected products", 2)
trigger, labels, routing, final, switch, validation =
  preparation.scan(/^```yaml\n(.*?)^```/m).map { |snippet| YAML.safe_load(snippet.first) }
inputs = trigger.fetch("workflow_dispatch").fetch("inputs")
abort "dispatch needs both expected tips" unless
  inputs.keys.sort == %w[expected_dev expected_main] &&
  inputs.values.all? { |input| input["required"] && input["type"] == "string" }

# The original name applies only to branch-filtered pushes and PR merge refs.
# Match the published clauses directly rather than running an expression evaluator.
contexts = {
  ["pull_request", "refs/pull/1/merge"] => "PR quality",
  ["push", "refs/heads/dev"] => "Promotion CI",
  ["push", "refs/heads/main"] => "Main quality"
}
clauses = contexts.map do |(event, ref), context|
  target = event == "pull_request" ? "format('refs/pull/{0}/merge', github.event.number)" : "'#{ref}'"
  "github.event_name == '#{event}' && github.ref == #{target} && '#{context}'"
end
abort "unexpected original check names" unless
  job.fetch("name").gsub(/\n\s*/, " ") == "${{ #{clauses.join(' || ')} || 'Invalid CI request' }}"

gate = final.fetch("verdict")
result = gate.fetch("steps").first
abort "dispatch verdict must report the routed name and actual result" unless
  labels["name"] == "CI validation" && labels.dig("outputs", "context") == '${{ steps.route.outputs.context }}' &&
  gate["name"] == "${{ needs.check.outputs.context || 'Invalid CI request' }}" &&
  gate["needs"] == "check" && gate["if"] == '${{ always() }}' && !gate["continue-on-error"] &&
  result["env"] == { "CONTEXT" => '${{ needs.check.outputs.context }}', "RESULT" => '${{ needs.check.result }}' }

# The repository gate lints the original file. Also lint both guide stages.
invalid_refs = %w[refs/heads/main refs/heads/topic refs/heads/DEV refs/tags/dev]
["Promotion CI", "Dev integration"].each do |push_name|
  switched = push_name == "Dev integration"
  route = routing.first
  route = route.merge("env" => route.fetch("env").merge(switch)) if switched
  abort "wrong PR number binding" unless route.dig("env", "PR_NUMBER") == '${{ github.event.number }}'
  work = job.fetch("steps").map { |step| switched && step == steps.first ? validation.first : step }
  check = job.merge(labels).merge("steps" => [route] + work)
  abort "conditional validation" if check.key?("if") || check["continue-on-error"] ||
    [route, validation.first, result].any? { |step| step.key?("if") || step["continue-on-error"] }
  variant = workflow.merge("on" => events.merge(trigger), "jobs" => { "check" => check }.merge(final))
  variant.delete(true)
  lint, status = Open3.capture2e("actionlint", "-", stdin_data: YAML.dump(variant))
  abort lint unless status.success?

  cases = contexts.merge(["push", "refs/heads/dev"] => push_name,
                         ["workflow_dispatch", "refs/heads/dev"] => "Promotion CI")
  invalid_refs.each { |ref| cases[["workflow_dispatch", ref]] = nil }
  cases[["pull_request", "refs/pull/2/merge"]] = nil
  cases[["push", "refs/tags/dev"]] = nil
  cases.each do |(event, ref), expected|
    vars = route.fetch("env").merge("GITHUB_EVENT_NAME" => event, "GITHUB_REF" => ref,
                                    "PR_NUMBER" => "1", "GITHUB_OUTPUT" => "/dev/stdout")
    out, err, status = Open3.capture3(vars, "/bin/bash", "-c", route.fetch("run"), unsetenv_others: true)
    abort "wrong context for #{event} #{ref}: #{err}" unless
      status.success? == !expected.nil? && out == (expected ? "context=#{expected}\n" : "")
    %w[success failure cancelled skipped].each do |outcome|
      vars = { "CONTEXT" => out.chomp.sub(/^context=/, ""), "RESULT" => outcome }
      passed = system(vars, "/bin/bash", "-c", result.fetch("run"), unsetenv_others: true)
      abort "wrong verdict for #{event} #{ref} #{outcome}" unless passed == (!expected.nil? && outcome == "success")
    end
  end
end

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

# Exercise the guide's task inside a selected job. The reader and test command
# stand in for repository-owned run history and the native test runner.
reuse = guide.split("### Reusing a task result", 2).fetch(1)[/^```python\n(.*?)^```/m, 1]
server = reuse + <<~'PYTHON'
  import json
  import sys
  target, prior, allowed = json.load(sys.stdin)
  server_tests(target, (lambda: prior) if allowed else None)
PYTHON
runner = "import os, sys\nprint(sys.argv[1])\nraise SystemExit(int(os.environ['TEST_EXIT']))"
target = { "head" => "a" * 40, "task" => "server-tests", "scope" => "all unit tests",
           "command" => ["python3", "-c", runner, "executed"], "definition" => "recipe and script digest",
           "inputs" => "source and fixture digest", "dependencies" => "locked modules",
           "tools" => "pinned toolchain", "flags" => "readonly", "platform" => "linux/amd64",
           "environment" => "test image", "executor" => "trusted runner", "trust" => "internal" }
prior = target.merge("attempt_url" => "https://example.org/runs/42/attempts/1", "result" => "success")
check_task = lambda do |record, reused: false, allowed: true, fail: false|
  data = JSON.generate([target, record, allowed])
  env = { "TEST_EXIT" => fail ? "1" : "0" }
  out, error, status = Open3.capture3(env, "python3", "-c", server, stdin_data: data)
  expected = reused ? out.include?(prior["attempt_url"]) && !out.include?("executed") : out == "executed\n"
  abort "unexpected server test decision for #{record}: #{error}" unless expected && status.exitstatus == (fail ? 1 : 0)
  verify.call(success.merge("SERVER" => status.success? ? "success" : "failure"), !fail)
end
check_task.call(prior, reused: true)
check_task.call(prior, allowed: false)
check_task.call(nil)
check_task.call({ "result" => "success", "tree" => "same", "cache_hit" => true })
(target.keys - %w[command definition]).each { |key| check_task.call(prior.merge(key => "changed")) }
# Keep the name and product inputs fixed. Only the candidate command may run.
[prior.merge("command" => ["old-runner", "-c", runner, "executed"]),
 prior.merge("command" => ["python3", "-c", runner, "old argument"]),
 prior.merge("definition" => "changed script digest"),
 prior.reject { |key, _| key == "command" },
 prior.reject { |key, _| key == "definition" }].each do |record|
  check_task.call(record)
  check_task.call(record, fail: true)
end
check_task.call(prior.merge("attempt_url" => ""))
check_task.call(prior.reject { |key, _| key == "tools" })
check_task.call(prior.merge("result" => "cancelled"))
check_task.call(prior.merge("dependencies" => "changed"), fail: true)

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
recheck = job.fetch("steps").last
abort "unbound promotion inputs or final tip check" unless
  range["id"] == "range" && range["env"]["EXPECTED_MAIN"] == '${{ github.event.inputs.expected_main }}' &&
  range["env"]["EXPECTED_DEV"] == '${{ github.event.inputs.expected_dev }}' &&
  recheck["if"] == "github.ref == 'refs/heads/dev'" && !recheck["continue-on-error"] &&
  recheck["env"]["BASE"] == '${{ steps.range.outputs.base }}'
abort "full suite must not depend on a change list" if
  job.fetch("steps").any? { |s| s["run"].to_s.match?(/\bgit diff\b|ci-changes/) }

# Run the optional fragments from the guide against the same verified endpoints.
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
          "GITHUB_OUTPUT" => File.join(temp, "output"), "GITHUB_REPOSITORY" => "org/example",
          "GITHUB_EVENT_NAME" => "push", "GITHUB_REF" => "refs/heads/dev" }
  # No network or consumer commands. Exercise the published shell with synthetic refs.
  remote = <<~'BASH'
    gh() {
      case "$*" in
        "api repos/org/example/git/ref/heads/main --jq .object.sha") echo "$REMOTE_MAIN" ;;
        "api repos/org/example/git/ref/heads/dev --jq .object.sha") echo "$REMOTE_DEV" ;;
        *) exit 1 ;;
      esac
    }
  BASH
  verify_range = remote + range.fetch("run")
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
    remote_main = git.call("for-each-ref", "--format=%(objectname)", "refs/remotes/origin/main")
    inputs = env.merge("GITHUB_SHA" => sha, "REMOTE_DEV" => sha, "REMOTE_MAIN" => remote_main).merge(overrides)
    _, error, status = Open3.capture3(inputs, "/bin/bash", "-c", verify_range, chdir: dir, unsetenv_others: true)
    abort "unexpected range result for #{sha}: #{error}" unless status.success? == !expected.nil?
    next unless expected

    inputs.merge!("RUNNER_TEMP" => temp, "GITHUB_STEP_SUMMARY" => File::NULL, "GITHUB_OUTPUT" => "/dev/stdout")
    _, error, status = Open3.capture3(inputs, "/bin/bash", "-c", verify_range + diff,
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
  check_range.call(server, suites) # no PR evidence on a direct push
  env["PR_COVERED"] = "true"
  check_range.call(server, %w[server])
  dispatch = { "GITHUB_EVENT_NAME" => "workflow_dispatch", "EXPECTED_MAIN" => base, "EXPECTED_DEV" => server }
  check_range.call(server, %w[server], dispatch)
  abort "missing verified base" unless File.readlines(env["GITHUB_OUTPUT"]).last == "base=#{base}\n"
  invalid_refs.each { |ref| check_range.call(server, nil, dispatch.merge("GITHUB_REF" => ref)) }
  [{ "EXPECTED_MAIN" => server }, { "EXPECTED_DEV" => base },
   { "EXPECTED_MAIN" => "" }, { "EXPECTED_DEV" => "" }, { "REMOTE_MAIN" => server }, { "REMOTE_DEV" => base }].each do |wrong|
    check_range.call(server, nil, dispatch.merge(wrong))
  end
  tips = { "GITHUB_SHA" => server, "BASE" => base, "REMOTE_MAIN" => base, "REMOTE_DEV" => server }
  [{}, { "REMOTE_MAIN" => server }, { "REMOTE_DEV" => base }, { "BASE" => "" }].each do |change|
    passed = system(env.merge(tips).merge(change), "/bin/bash", "-c", remote + recheck.fetch("run"), unsetenv_others: true)
    abort "wrong final tip result for #{change}" unless passed == change.empty?
  end

  proof = File.join(temp, "scripts/verified-pr-integration")
  File.write(proof, "#!/bin/sh\nexit \"$PROOF_STATUS\"\n")
  File.chmod(0700, proof)
  route = "just() { echo \"$*\"; }\n" + validation.first.fetch("run")
  [[{}, "dev-integration"], [{ "PROOF_STATUS" => "1" }, "ci"], [dispatch, "ci"], [main, "ci"],
   [{ "GITHUB_EVENT_NAME" => "pull_request", "GITHUB_REF" => "refs/pull/1/merge" }, "ci"]].each do |event, expected|
    context = env.merge("GITHUB_SHA" => server, "GITHUB_EVENT_PATH" => "event", "PROOF_STATUS" => "0").merge(event)
    out, error, status = Open3.capture3(context, "/bin/bash", "-c", route, chdir: temp, unsetenv_others: true)
    abort "wrong validation for #{event}: #{error}" unless status.success? && out.strip == expected
  end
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
