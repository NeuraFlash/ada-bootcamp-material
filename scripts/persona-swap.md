# Testing as a persona: swap the permission set group

Each org a test runs in (br-test and br-uat, never br-prod) has one test user on a minimum-access profile. To test
"as" a persona, give the test user that persona's group, log in as the test user, and take the group away when done.
The admin plays the second person where a test needs two (for example, the test user submits and the admin approves).
Rules that need several users at once are proven in Apex tests with `System.runAs`, not by hand.

The four groups (in `personas/`):

| Group | Persona |
|---|---|
| `BR_Sales_Rep` | Sales rep |
| `BR_Sales_Manager` | Sales manager |
| `BR_Service_Desk` | Service desk agent |
| `BR_Install_Coordinator` | Install coordinator |

## The test user (once per org)

If the org has no test user yet:

```
sf org create user --target-org br-test --set-alias br-test-user profileName="Minimum Access - Salesforce"
```

The same with `--target-org br-uat --set-alias br-uat-user`. One test user per org is enough; licences are scarce.

## Why not `sf org assign permset`

`sf org assign permset --name` looks the name up as a permission set, not a permission set group, so it can't assign
`BR_Sales_Rep` (checked against the help of sf 2.137.7; the real call is tried once when the kit is next provisioned).
The swap writes the assignment row itself.

## Assign a group

Read the two ids first:

```
sf data query -q "SELECT Id FROM User WHERE Username = '<test user>'" --target-org br-test
sf data query -q "SELECT Id FROM PermissionSetGroup WHERE DeveloperName = '<group>'" --target-org br-test
```

Then:

```
sf data create record --sobject PermissionSetAssignment --values "AssigneeId=<user id> PermissionSetGroupId=<group id>" --target-org br-test
```

Check: this lists the group while it is assigned.

```
sf data query -q "SELECT PermissionSetGroup.DeveloperName FROM PermissionSetAssignment WHERE AssigneeId = '<user id>' AND PermissionSetGroupId != null" --target-org br-test
```

## Take a group away

```
sf data query -q "SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = '<user id>' AND PermissionSetGroupId = '<group id>'" --target-org br-test
sf data delete record --sobject PermissionSetAssignment --record-id <assignment id> --target-org br-test
```

For br-uat, use the same commands with `--target-org br-uat`. Never run them against br-prod: persona users stay
out of it.

Give the test user one persona group at a time, so a test shows what that persona alone can do.
