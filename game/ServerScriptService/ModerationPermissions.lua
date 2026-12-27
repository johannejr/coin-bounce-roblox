-- ModerationPermissions.lua
-- Server-only permission rules for Coin Bounce moderation.
--
-- IMPORTANT:
-- 1. Keep this ModuleScript in ServerScriptService, never ReplicatedStorage.
-- 2. Pass staffRecords loaded by a server script from a server-only DataStore.
-- 3. Never accept a role, permission, or staffRecords table from a client.
-- 4. The caller must supply the configured OwnerUserId; do not guess it.

local ModerationPermissions = {}

ModerationPermissions.Roles = {
    Owner = "Owner",
    SeniorModerator = "SeniorModerator",
    Moderator = "Moderator",
}

-- These are permission names, not role names.
local ROLE_PERMISSIONS = {
    Owner = {
        ReviewReports = true,
        ResolveReports = true,
        ChangeReportPriority = true,
        RequestReportEvidence = true,
        ReopenReports = true,
        IssuePlayerWarnings = true,
        IssueTemporaryBans = true,
        IssuePermanentBans = true,
        UnbanPlayers = true,
        ReviewPlayerAppeals = true,
        OverrideModeratorDecisions = true,

        PromoteModeratorToSenior = true,
        RemoveModerator = true,
        RemoveSeniorModerator = true,
        DemoteSeniorModerator = true,
        IssueStaffWarnings = true,
        SuspendStaff = true,
        ReviewStaffSuspensionAppeals = true,
        ViewPlayerModerationHistory = true,
        ViewCompleteStaffAuditHistory = true,
        AuthoriseExternalEvidenceSharing = true,
    },

    SeniorModerator = {
        ReviewReports = true,
        ResolveReports = true,
        ChangeReportPriority = true,
        RequestReportEvidence = true,
        ReopenReports = true,
        IssuePlayerWarnings = true,
        IssueTemporaryBans = true,
        IssuePermanentBans = true,
        UnbanPlayers = true,
        ReviewPlayerAppeals = true,
        OverrideModeratorDecisions = true,

        PromoteModeratorToSenior = true,
        RemoveModerator = true,
        RemoveSeniorModerator = true,
        DemoteSeniorModerator = true,
        IssueStaffWarnings = true,
        SuspendStaff = true,
        ReviewStaffSuspensionAppeals = true,
        ViewPlayerModerationHistory = true,
        ViewCompleteStaffAuditHistory = true,
        AuthoriseExternalEvidenceSharing = false,
    },

    Moderator = {
        ReviewReports = true,
        ResolveReports = true,
        ChangeReportPriority = true,
        RequestReportEvidence = true,
        ReopenReports = true,
        IssuePlayerWarnings = true,
        IssueTemporaryBans = true,

        -- All staff can remove ordinary Moderators, as selected.
        RemoveModerator = true,
    },
}

local function isPositiveUserId(userId)
    return typeof(userId) == "number"
        and userId > 0
        and userId == math.floor(userId)
end

-- staffRecords must come from a server-only source and use string UserId keys:
-- ["123456"] = { Role = "Moderator", Status = "Active" }
function ModerationPermissions.GetRole(userId, ownerUserId, staffRecords)
    if not isPositiveUserId(userId) then
        return nil
    end

    if not isPositiveUserId(ownerUserId) then
        warn("ModerationPermissions: OwnerUserId has not been configured.")
        return nil
    end

    if userId == ownerUserId then
        return ModerationPermissions.Roles.Owner
    end

    if typeof(staffRecords) ~= "table" then
        return nil
    end

    local record = staffRecords[tostring(userId)]
    if typeof(record) ~= "table" or record.Status ~= "Active" then
        return nil
    end

    if record.Role == ModerationPermissions.Roles.SeniorModerator then
        return ModerationPermissions.Roles.SeniorModerator
    end

    if record.Role == ModerationPermissions.Roles.Moderator then
        return ModerationPermissions.Roles.Moderator
    end

    return nil
end

function ModerationPermissions.HasPermission(role, permissionName)
    if typeof(role) ~= "string" or typeof(permissionName) ~= "string" then
        return false
    end

    local permissions = ROLE_PERMISSIONS[role]
    return permissions ~= nil and permissions[permissionName] == true
end

-- Convenience check: resolve the role from trusted server data, then check it.
function ModerationPermissions.Can(userId, ownerUserId, staffRecords, permissionName)
    local role = ModerationPermissions.GetRole(userId, ownerUserId, staffRecords)
    if not role then
        return false, nil
    end

    return ModerationPermissions.HasPermission(role, permissionName), role
end

return ModerationPermissions
