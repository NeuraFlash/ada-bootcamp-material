# Instructions for Claude: BrightRoof bootcamp org setup

You're helping an ADA (Agentic Delivery Architect) set up their Salesforce orgs for the NeuraFlash ADA Bootcamp project, BrightRoof Solar. The steps are in `SETUP.md`. Follow them in order.

## How to work

- Work through `SETUP.md` one step at a time. After each step, report what ran and what the check showed, then go on. Stop and ask only when a step fails or needs the person (signup, browser login, Setup clicks).
- Use the aliases `br-prod`, `br-test` and `br-uat` exactly. ADF and the course material expect them.
- Deploy with the `nf-deploy` agent when it is installed and works here; otherwise run exactly the `sf project deploy start` commands SETUP.md lists, against br-prod, br-test or br-uat, and nothing else. Never deploy with a hand-built package or from another folder.
- Never run the seed script, or any data change, against an org other than these three.
- Change nothing in `baseline/` during setup. It's the client's existing configuration, deliberately as the client left it. Whether it needs to change is part of the project, decided later through ADF intents. If a baseline deploy fails, report the error. Don't edit the metadata to get it through.
- The checks are read-only: `scripts/check-ai.sh` and `scripts/check-org.apex`. Run them as often as needed.
- In step 8, only copy files from the Capstone Material folder into the person's own project folder. Never edit, move or delete anything in the source folder, and never share the project folder with anyone unless the person asks.
- Report results in plain words, with one table per org at the end of step 7. Don't say a step worked unless its check passed.

## What's in this repo

| Path | What it is |
|---|---|
| `SETUP.md` | The setup steps, checks and troubleshooting |
| `config/scratch-def.json` | Scratch org definition: Enterprise edition, Agentforce, Quotes and Entitlements on |
| `config/scratch-def-no-ai.json` | The same without Agentforce. Only when the first fails on `Einstein1AIPlatform` |
| `org-settings/` | Settings for br-prod: Quotes, Entitlements, flows deploy as active, Private org-wide defaults |
| `baseline/` | BrightRoof's existing Service Cloud configuration (the client's code) |
| `personas/` | Persona permission set groups (BR_Sales_Rep, BR_Sales_Manager, BR_Service_Desk, BR_Install_Coordinator): BrightRoof's existing access, in all three orgs and in the code repo (SETUP.md steps 3, 5b and 9) |
| `scripts/seed-data.apex` | Seed data: accounts, contacts, existing cases, product packages, legacy leads and opportunities. Safe to rerun |
| `scripts/check-org.apex` | Org, baseline and seed checks, and the org's shape (sharing, rules, price books), printed as `CHECK <name> PASS, FAIL or INFO - <detail>` |
| `scripts/persona-swap.md` | How to test as a persona: give the test user a persona group, and take it away |
| `scripts/check-ai.sh` | Whether Einstein generative AI and Agentforce are on in an org |

## Limits to keep in mind

- A Developer Edition Dev Hub allows 3 active scratch orgs and 6 new ones in 24 hours. Don't create scratch orgs that `SETUP.md` doesn't ask for.
- Scratch orgs last at most 30 days. Create them with `--duration-days 30`.
- User licenses are scarce. A Developer Edition and these scratch orgs have only a handful of Salesforce licenses; `check-org.apex` reports how many are free. Each of br-test and br-uat gets one test user on a minimum-access profile; br-prod gets none. To test as a persona, swap that user's persona group with `scripts/persona-swap.md`. Rules that need several users are proven in Apex tests with `System.runAs`.
- The project's name is the person's bootcamp Slack channel name (for example `ada-01-bootcamp`). Use it for the Drive project folder and the code repo name.
- Everything here is fictional training data. Don't add real customer data, real people's details or credentials to any org or file.
