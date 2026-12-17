# Catalog browser test

The test creates a service item with a sale price of $12.34 and a purchase price of $8.76. It reopens the item, changes the sale price to $13.45, and reloads to confirm both prices persisted independently. It then deletes the item and verifies its absence.

## GitHub Actions

The opt-in **Catalog browser test** workflow builds the selected revision and starts Akaunting with a fresh SQLite database, a synthetic administrator and log-only mail. testRigor connects through its localhost tunnel. Each run uses the checked-out test and rules, and the runner discards the fixture after the job.

Configure these values under **Settings → Secrets and variables → Actions** in the repository that will run the workflow.

| Kind | Name | Value |
| --- | --- | --- |
| Variable | `TESTRIGOR_SUITE_ID` | ID of an idle desktop Chrome suite for this workflow |
| Secret | `TESTRIGOR_CI_TOKEN` | CI token for that suite |
| Secret | `AKAUNTING_API_KEY` | Key for an Akaunting account whose plan allows the fixture to open creation forms |

Create and apply the `run-catalog-e2e` label on a PR whose head branch is in the same repository. This also works on a PR opened within a fork while the workflow is still under review. Once the workflow is on the default branch, **Actions → Catalog browser test → Run workflow** can run it on a selected branch. Use the Actions log for the testRigor run link and the `catalog-browser-test` artifact for JUnit results.
