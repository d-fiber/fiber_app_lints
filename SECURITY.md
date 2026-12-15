# Security policy

## Reporting a vulnerability

Report a vulnerability privately, never in a public issue, a pull request or a
discussion: until a fix ships, every project whose analysis loads this plugin is
exposed by what the report says.

Open the **Security** tab of this repository and choose **Report a vulnerability**. The
report reaches the maintainers only, and the conversation, the fix and the advisory stay
private until the advisory is published. If the button is missing, write to the
maintainer who publishes the releases, `daf-ep` on GitHub, and ask for a private channel
before sending any detail.

A useful report says:

- the version or commit, for example `v1.0.0`;
- what an attacker does, and what they obtain;
- the smallest project or file that shows it, ideally a failing test;
- whether the flaw needs a setting a project would not normally use.

## What happens next

| Step | Within |
| --- | --- |
| a first answer that the report was read | 3 working days |
| an assessment: accepted or declined, with the reason, and a severity | 10 working days |
| a fix on `main` for a high or critical severity | 30 days |

A fix ships in a release whose notes name the advisory, and the reporter is credited
in it unless they ask not to be.

## Scope

In scope, on the latest release and on `main`: the plugin and its rules, the quick fixes
and the files they write, the reading of the assets, the strings, the theme and the code
that `assets.dart`, `strings.dart`, `theme.dart` and `code.dart` give, and the workflows
of `.github/`.

Out of scope: the commands of `fiber_app` that use these libraries, whose reports go to
`d-fiber/fiber_app`; a flaw of a dependency that this package does not make reachable; a
project that misuses what it is given.

## Supported versions

Only the latest release and `main` receive security fixes.
