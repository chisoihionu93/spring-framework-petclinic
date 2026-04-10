using './main.bicep'

// ── Required parameters ───────────────────────────────────────────────────────
// Replace ALL placeholder values before deploying.

param baseName = 'petclinic'

// ── Entra ID administrator (required) ─────────────────────────────────────────
// The object ID and login of the Entra ID user, group, or service principal that
// will act as the SQL Server DBA.  This identity must exist before deployment.
//
// Get your own object ID:
//   az ad signed-in-user show --query id -o tsv
// Get a group's object ID:
//   az ad group show --group "petclinic-db-admins" --query id -o tsv

param entraAdminObjectId = 'REPLACE_WITH_ENTRA_OBJECT_ID'
param entraAdminLogin    = 'REPLACE_WITH_UPN_OR_GROUP_NAME'  // e.g. you@example.com

// Disable SQL username/password logins — only Entra ID tokens are accepted.
// Set to false temporarily if you need break-glass SQL access during migration.
param entraIdOnly = true

// ── Optional break-glass SQL admin ────────────────────────────────────────────
// Uncomment if you want a SQL username/password fallback (entraIdOnly must be false).
// Store the password in a Key Vault reference or CI/CD secret — never commit it here.
// param sqlAdminLogin    = 'petclinicadmin'
// param sqlAdminPassword = 'REPLACE_WITH_STRONG_PASSWORD'

// ── Optional: restrict access to specific client IPs ──────────────────────────
// param allowedClientIpRanges = [
//   { startIp: '1.2.3.4', endIp: '1.2.3.4' }
// ]
