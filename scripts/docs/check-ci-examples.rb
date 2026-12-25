# Only the examples in this governance repository are inputs.
require "json"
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

# Exercise the published shell predicate itself, with no checkout or credentials.
verdict = YAML.safe_load(File.read(File.join(examples, "ci-verdict.yml"))).fetch("verdict")
abort "verdict must run after all dependencies" unless
  verdict.fetch("name") == job.fetch("name") && verdict.fetch("if") == '${{ always() }}' &&
  verdict.fetch("needs") == %w[quality browser]
script = verdict.fetch("steps").first.fetch("run")
results = %w[success failure cancelled skipped] + [""]
results.product(["true", "false", ""], results).each do |quality, selected, browser|
  env = { "QUALITY" => quality, "SELECTED" => selected, "BROWSER" => browser }
  expected = quality == "success" &&
    ((selected == "true" && browser == "success") || (selected == "false" && browser == "skipped"))
  passed = system(env, "/bin/bash", "-e", "-c", script, unsetenv_others: true)
  abort "unexpected verdict for #{env}" unless passed == expected
end
