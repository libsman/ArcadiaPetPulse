# Release guide

## First release

Create the Chronicles of Arcadia project using the [description](CURSEFORGE.md) and [square logo](../assets/ArcadiaPetPulse.png). Add the numeric project ID to the Actions repository variable CURSEFORGE_PROJECT_ID. Place an author upload token in the Actions repository secret CURSEFORGE_API_TOKEN. Do not store it in a file or issue.

Start with v2.7.1 only. Previous feature milestones are documented in the changelog. If the first ZIP was submitted manually, skip automatic upload for that release to avoid duplicates. Subsequent versions can use the normal process below.

## Each version

1. Update Core.lua and the changelog. Push to main. The checks workflow runs the Lua 5.1 and upload tests, builds the ZIP and saves it as an artifact.
2. Extract the GitHub artifact wrapper once. Attach the inner ArcadiaPetPulse-X.Y.Z.zip to a GitHub release for the same commit, tagged vX.Y.Z. Review the release notes before publishing.
3. Publishing the release runs Publish to CurseForge. It checks the version and compares the ZIP with the tagged files before uploading the attached ZIP. A prerelease becomes a beta. A regular release becomes a release.
4. Check the workflow and CurseForge review status. The upload receipt on the GitHub release prevents repeated uploads. If the receipt is missing after an error, check the project files before retrying.

Manual dispatch defaults to verification only. It needs an existing published release and its ZIP. It does not check CurseForge credentials. Never submit the same version manually and automatically.

The upload tooling is adapted from Blackkid's Arcadia Weapon Planner project. The CurseForge game version follows its configuration.
