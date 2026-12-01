import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import test from "node:test";

const rules = process.env.GAG_RULES;
assert.ok(rules, "GAG_RULES must point to a guard-and-guide rules.toml");

function denied(command) {
	const result = spawnSync("guard-and-guide", ["--config", rules], {
		input: JSON.stringify({ tool_name: "Bash", tool_input: { command } }),
		encoding: "utf8",
	});
	return /git checkout/.test(result.stdout + result.stderr);
}

for (const command of [
	"git checkout main",
	"git checkout -- file",
	"git -C /tmp/repo checkout main",
	"rtk git checkout main",
	"git\tcheckout main",
	'git "checkout" main',
	"git checkout-index -a -f",
]) {
	test(`blocks ${JSON.stringify(command)}`, () => {
		assert.equal(denied(command), true);
	});
}

for (const command of [
	"git sparse-checkout set modules",
	"git sparse-checkout list",
	"git -C /tmp/repo sparse-checkout init --cone",
	"git status",
]) {
	test(`allows ${JSON.stringify(command)}`, () => {
		assert.equal(denied(command), false);
	});
}
