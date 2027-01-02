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
	return /git push/.test(result.stdout + result.stderr);
}

for (const command of [
	"git push origin main",
	"git push",
	"git -C /tmp/repo push",
	"rtk git push",
	"cd x && git push origin main",
	"git\tpush",
	'git "push" origin main',
	"git 'push'",
	"git push origin stash",
	"git stash push && git push",
	"git stash; git push",
	"git stash push\ngit push",
	"git -C refresh push",
	"git -C /x/stash push",
	"git -C  stash  push",
	"git -C my\\ stash push",
	"git -C 'my stash' push",
	'git "-C" stash push',
	"git > stash push",
	"git \\\npush",
	"git \\\n  push",
	"git \\\r\n  push",
	"git -C 'C:\\x\\' push",
	"git -C C:\\\\ push",
	"Git.exe push",
	"git -C foo\\  push",
	"git \\-C stash push",
	"git $'-C' stash push",
	"git -C \\\n  stash push",
]) {
	test(`blocks ${JSON.stringify(command)}`, () => {
		assert.equal(denied(command), true);
	});
}

for (const command of [
	"cat modules/pi/tests/deny-git-push.test.mjs",
	"rg git-push README.md",
	"ls modules/pi/extensions/deny-git-push.ts",
	"git status",
	"git stash push",
	"git stash  push",
	"git stash push -m wip -- a.txt",
	"git stash push -- src/push.rs",
	"git stash \\\npush -m wip",
	"git stash \\\n  push -m wip",
	"git -C /x stash push",
	"git status -s && git stash push",
	"git status\nsh push.sh",
	"git pull;sh push.sh",
	'git commit -m "Push notifications: fix retry"',
]) {
	test(`allows ${JSON.stringify(command)}`, () => {
		assert.equal(denied(command), false);
	});
}
