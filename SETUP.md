# BrightRoof Solar org setup

Sets up the three Salesforce orgs an ADA uses for the bootcamp project. BrightRoof Solar is a fictional company; every name, address and price in this repo is invented.

| Alias | What it is | Role in the project |
|---|---|---|
| `br-prod` | Your Developer Edition org, with Agentforce | BrightRoof's live org. Stands in for production, and is also your Dev Hub |
| `br-test` | Scratch org | The test org: builds are deployed and tested here |
| `br-uat` | Scratch org | User acceptance testing |

All three start the same way: org settings, then BrightRoof's existing Service Cloud setup (the `baseline/` folder) and its persona permission set groups (the `personas/` folder), then seed data. The new work in the SOW is built later, through ADF. None of it goes in by hand.

**When to do this:** in the days just before the bootcamp, so the scratch orgs are fresh. They last 30 days.

## Who does what

Steps marked **(you)** need a browser and your own login. Claude does everything else and reports back after each step.

## Before you start

- Salesforce CLI installed and up to date (`sf update`). `sf --version` shows `@salesforce/cli/2.x`.
- Git, and this repo cloned. Run Claude Code from the repo's root folder.
- The nf-delivery plugin is installed in Claude Code. Claude deploys with its `nf-deploy` agent when it is installed and works here; otherwise Claude runs exactly the `sf project deploy start` commands this file lists, against br-prod, br-test or br-uat, and nothing else.

## Step 1. Developer Edition org (you)

1. Sign up for a Salesforce Developer Edition org that includes Agentforce, from developer.salesforce.com. Use your work email. Don't reuse an org you already use for other work.
2. Turn on Dev Hub: **Setup → Dev Hub → Enable Dev Hub**.
3. Tell Claude you're ready. Claude runs this, and you log in in the browser window that opens:

```
sf org login web --alias br-prod --set-default-dev-hub
```

**Check:** `sf org list` shows `br-prod` marked as the default Dev Hub.

## Step 2. Check br-prod before changing it

```
scripts/check-ai.sh br-prod
sf apex run --target-org br-prod --file scripts/check-org.apex
```

Read the `CHECK` lines (in the Apex output they come after `USER_DEBUG`).

- `einstein-generative-ai` and `agentforce` should be `PASS`. The SOW doesn't need them; only the bonus Install Assistant (B5 in the change order) does. If either fails, note it and go on. To turn them on, see [Agentforce is off](#agentforce-is-off).
- `quotes-enabled`, and everything starting `baseline-` or `seed-`, fails at this point. That's expected; the next steps fix them.

## Step 3. Deploy org settings and the baseline to br-prod

Claude deploys with the `nf-deploy` agent when it is installed and works here; otherwise it runs exactly the `sf project deploy start` commands below, and nothing else. br-prod is a Developer Edition, so it deploys directly.

1. Deploy `org-settings/`. This turns on Quotes and Entitlements, lets flows deploy as active, and makes the org-wide defaults Private (Account, Lead, Opportunity and Case Private; Contact controlled by its account), the same as the scratch orgs.
2. Deploy `baseline/` and run its own tests (`CaseTriggerHandlerTest`). br-prod is a production-type org, so Apex needs passing tests to deploy. Running only the baseline's tests keeps other code already in the org out of the way.
3. Deploy `personas/`: the four persona permission set groups (`BR_Sales_Rep`, `BR_Sales_Manager`, `BR_Service_Desk`, `BR_Install_Coordinator`). They are BrightRoof's existing access, so they live in every org a wave deploys to. They hold no Apex, so no tests run. No persona users go in br-prod.

```
sf project deploy start --target-org br-prod --source-dir org-settings
sf project deploy start --target-org br-prod --source-dir baseline --test-level RunSpecifiedTests --tests CaseTriggerHandlerTest
sf project deploy start --target-org br-prod --source-dir personas
```

**Check:** all three deploys (`org-settings`, `baseline`, `personas`) succeed, and the tests in `CaseTriggerHandlerTest` pass.

## Step 4. Create the scratch orgs

```
sf org create scratch --definition-file config/scratch-def.json --alias br-test --duration-days 30 --target-dev-hub br-prod --wait 15
sf org create scratch --definition-file config/scratch-def.json --alias br-uat --duration-days 30 --target-dev-hub br-prod --wait 15
```

- A Developer Edition Dev Hub allows 3 active scratch orgs and 6 new ones a day. Don't create spares.
- If creation fails because of `Einstein1AIPlatform`, see [Agentforce is off](#agentforce-is-off).

## Step 5. Deploy the baseline to both scratch orgs

The scratch definition already turns on the org settings and sets the same Private org-wide defaults, so only the baseline is deployed. Claude deploys with the `nf-deploy` agent when it is installed and works here; otherwise it runs exactly the `sf project deploy start` commands below, and nothing else.

```
sf project deploy start --target-org br-test --source-dir baseline
sf project deploy start --target-org br-uat --source-dir baseline
```

## Step 5b. Deploy the persona groups to both scratch orgs

The same four groups as br-prod, so a build's change to a group deploys the same way to every org.

```
sf project deploy start --target-org br-test --source-dir personas
sf project deploy start --target-org br-uat --source-dir personas
```

**Check:** both deploys succeed. In each org, `sf data query -q "SELECT DeveloperName, Status FROM PermissionSetGroup WHERE DeveloperName LIKE 'BR\_%'" --target-org <alias>` lists the four groups, each `Updated`.

The persona test user (one per scratch org) and how to swap its group are in `scripts/persona-swap.md`. Create it when a test first needs it, not during setup.

## Step 6. Seed data in all three orgs

For each of `br-prod`, `br-test` and `br-uat`:

```
sf org assign permset --name Service_Desk_Power --target-org <alias>
sf apex run --target-org <alias> --file scripts/seed-data.apex
```

**Check:** the output has `SEED done - 12 accounts, 12 contacts, 24 cases, 7 products, 8 leads, 6 opportunities`. A second run prints `SEED skipped` and changes nothing. In an org seeded before leads and opportunities were added, a run adds only those (`SEED done - 0 accounts, ... 8 leads, 6 opportunities`). If the org has no `Qualified` lead status, a `SEED note` line says which status the two qualified leads got.

The seed data is a starting point for testing and demos. The SOW has no data migration (SOW 2.3.1). Don't build anything that depends on specific seed records.

## Step 7. Check all three orgs

For each alias:

```
scripts/check-ai.sh <alias>
sf apex run --target-org <alias> --file scripts/check-org.apex
```

Claude then gives you one table: org, then every check with PASS, FAIL or INFO. Everything should pass, apart from `agentforce` and `einstein-generative-ai`, which only the bonus Install Assistant needs.

Then a second table compares br-prod with br-test on the shape INFO lines. A difference is not a failure, but every one must be either fixed by these steps or listed under [Drift traps](#drift-traps):

| INFO line | What it shows | Expected after setup |
|---|---|---|
| `owd` | Org-wide defaults for Account, Contact, Lead, Opportunity, Case | The same in both: Private, Contact controlled by parent |
| `assignment-rules` | Active assignment rules | br-test: none. br-prod: none for Case after step 7b; any other is a drift trap |
| `duplicate-rules` | Duplicate rules, active and inactive | May differ: a drift trap |
| `price-books` | Price books, the standard one marked | br-test: the standard one only. br-prod: may have another: a drift trap |
| `case-entitlement-field` | Whether `Case.EntitlementId` exists | May differ: a drift trap |
| `licenses-*` | Free user licences | For information only |

## Step 7b. Turn off the sample Case assignment rule in br-prod (you)

A new Developer Edition comes with an active Case assignment rule named `Standard` that nobody at BrightRoof wrote. Turn it off so the project's routing work doesn't fight it: **Setup → Case Assignment Rules → Standard**, then **Edit**, untick **Active**, and **Save**. br-test and br-uat don't have it.

**Check:** `sf data query -q "SELECT Name, Active FROM AssignmentRule WHERE SobjectType = 'Case'" --target-org br-prod` shows no active rule.

## Step 8. Your project folder in Google Drive

Your project is named after your bootcamp Slack channel, for example `ada-01-bootcamp`. Your project documents live in a Google Drive folder with exactly that name. It holds the SOW, the change order and the client call notes, which are the project artifacts you work from. The SOW sets the scope for the day. The change order is bonus work: it isn't signed, and nothing in it is in scope until both releases in the SOW are live. The calls covered more than both.

Claude needs the Google Drive connector for this step (Claude settings → Connectors → Google Drive).

1. Ask the person for their bootcamp Slack channel name. Use it exactly as written, lowercase with hyphens, for example `ada-01-bootcamp`.
2. Look in their Drive for a folder with that name that they own. If there is one, use it. If not, create it in My Drive.
3. List every file in the source folder **Capstone Material**: https://drive.google.com/drive/folders/1FLDb2Oa-3EKodYJfZFt5RoiJ8RwHfjdR (folder id `1FLDb2Oa-3EKodYJfZFt5RoiJ8RwHfjdR`). If it has subfolders, recreate each one inside the project folder, with the same name, and copy its files into it. Skip a subfolder named `Facilitator only` and everything in it: it is for the facilitator, not for participants.
4. Copy each file into the project folder with the same title. Skip any file that's already there with the same title, so running this step again copies only what's missing.
5. Check that the project folder has the same number of files as the source folder, not counting the `Facilitator only` subfolder, and give the person the folder's link.

Copies are yours to edit; the source folder stays unchanged. If you can't open the source folder, ask your facilitator for access. Don't make your own copies of anything shared with you some other way.

When ADF onboarding asks for the project's documents, give it this folder's link.

## Step 9. Put the client's existing code in your code repo

The `baseline/` folder is BrightRoof's existing Service Cloud configuration, built by a previous contractor. In the project it lives in the client's code repository.

1. Create your code repo, named `<your-channel-name>-salesforce` (for example `ada-01-bootcamp-salesforce`). Copy into it `baseline/`, `sfdx-project.json` and `.forceignore`, rename `baseline` to `force-app`, and copy the contents of `personas/main/default/` into `force-app/main/default/` (`permissionsetgroups/` is new there and `permissionsets/` gains the four `BR_<persona>_Access` files; no file name clashes with the baseline's). Update `sfdx-project.json` to match: its only package directory is `force-app` (the kit's `org-settings` and `personas` entries are not copied).
2. Commit it as one commit: "BrightRoof existing configuration".
3. Push it, and give its address to ADF onboarding as the code repo.

Don't fix or change anything in it during setup. What's in it, and whether it can stay as it is, is part of the project.

## Step 10. Tell ADF about the orgs

During ADF onboarding (`onboard-project`), confirm the org table like this:

```
Org · Type · What we may do · Who says yes · Needed first · UAT
br-test · scratch · build and test (the test org) · announced · - · -
br-uat · scratch · deploy approved waves · the PM · br-test · users test here
br-prod · production · deploy after checks · the ADA · UAT sign-off, a passing validation · -
Where our part ends: production.
```

br-prod is a Developer Edition, so onboarding only suggests it for production. Say "production is br-prod" to confirm it. In the bootcamp it plays BrightRoof's live org, so the production gate applies to it like a real production org.

## Profiles

Profiles in this project carry no user permissions that a build depends on. A build never commits a whole profile it retrieved from an org; access ships in permission sets, added to the persona groups in `personas/` (in the code repo, `force-app`). The kit's `baseline/` and `personas/` hold no profiles.

## Drift traps

br-prod is a Developer Edition and br-test and br-uat are scratch orgs, so a few things differ between them. Setup fixes the org-wide defaults and the sample Case assignment rule. The rest are left as they are on purpose: a real client's production org differs from its test orgs too, and finding these before a production deploy is part of the project. Step 7's comparison table shows them. Don't fix them during setup.

- **Duplicate rules.** The set of standard duplicate rules, and which are active, can differ (a Developer Edition may lack the standard Contact rule).
- **Other assignment rules.** br-prod may have an active Lead assignment rule that the scratch orgs don't.
- **Price books.** br-prod may have a second price book named like the standard one.
- **`Case.EntitlementId`.** The scratch orgs have it; a Developer Edition may not. Warranty designs shouldn't rely on it.
- **Admin profile permissions.** The System Administrator profile's permissions differ between editions, which is one more reason builds never commit whole profiles.

## Troubleshooting

### A deploy fails because a scheduled job uses a class

Scheduled Apex locks the classes it uses, so a deploy that changes one of them fails while the job is scheduled. Before the deploy, note the job's name and schedule and delete it in **Setup → Scheduled Jobs**; after the deploy, schedule it again with the same name and schedule. Tell Claude which job you took off, so it is put back in every org.

### Agentforce is off

- **In br-prod:** check that the org was created through the Developer Edition signup that includes Agentforce. In **Setup → Einstein Setup**, turn on Einstein, then go to **Setup → Agentforce Agents** and turn on Agentforce. Run `scripts/check-ai.sh br-prod` again.
- **In a scratch org:** if creation fails on `Einstein1AIPlatform`, create both scratch orgs with `config/scratch-def-no-ai.json` instead, and tell your facilitator. The SOW doesn't need Agentforce. Only the bonus Install Assistant (B5 in the change order) does.

### A deploy fails on CaseStatus or the Support record type

The org has cases using a status value the baseline doesn't list. The baseline lists the values new Developer Edition orgs come with (New, Working, Escalated, On Hold, Closed). An org you've used before may have others. Report the value to your facilitator rather than editing the baseline.

### "The specified org br-prod is not a Dev Hub"

The CLI records whether an org is a Dev Hub when you log in. If you logged in before turning on Dev Hub, log in again: `sf org login web --alias br-prod --set-default-dev-hub`.

### Scratch org limit reached

`sf org list` shows the active scratch orgs. Delete one you don't need: `sf org delete scratch --target-org <alias>`.

### A flow has 50 versions

A flow keeps at most 50 versions in an org, and every deploy of a flow file saves a new one, even when the flow didn't change. From nf-delivery 0.73, ADF sends only the files a change touches, and in br-test it clears the old (Obsolete) versions itself, keeping a list of them. In br-uat or br-prod, or on an older version: in **Setup → Process Automation → Flows**, open the flow, click **View all versions**, and delete the Obsolete ones (the Active version can't be deleted). Then tell Claude it's done.

### br-test or br-uat expired and was created again

Both scratch orgs expire 30 days after they were created (step 4's `--duration-days 30`; `sf org list` shows the expiry date). Re-run step 4 for that org only (its own `sf org create scratch` line), then steps 5, 5b, 6 and 7 for it. A new scratch org holds only the baseline and the persona groups, so tell Claude "use full deploys for W-n once, br-test was recreated" (with your wave's number). Claude switches back to changed files after that try.

### The seed script fails

Check that the baseline deployed (step 3 or 5), and that `Service_Desk_Power` is assigned to you (step 6).
