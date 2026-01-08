AddCSLuaFile()
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")

include("shared.lua")

function ENT:Initialize()
    self:SetModel("models/props_phx/rt_screen.mdl")
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
    end

    self:SetUseType(SIMPLE_USE)
end

-- Optional: cycle broadcasters with USE
function ENT:Use(activator)
    self.NextSwitch = self.NextSwitch or 0
    if CurTime() < self.NextSwitch then return end
    self.NextSwitch = CurTime() + 0.5

    self.SelectedIndex = (self.SelectedIndex or 0) + 1
end

-- ============================================================
--  News TV Voice Broadcast
-- ============================================================

hook.Add("PlayerCanHearPlayersVoice", "NewsTV_VoiceRelay", function(listener, talker)
    if not IsValid(listener) or not IsValid(talker) then return end

    -- Talker must be using the news camera and broadcasting
    local wep = talker:GetActiveWeapon()
    if not IsValid(wep) then return end
    if wep:GetClass() ~= "weapon_newscamera" then return end
    if not wep:GetBroadcasting() then return end

    -- Listener must be near at least one News TV
    for _, tv in ipairs(ents.FindByClass("ent_news_tv")) do
        if not IsValid(tv) then continue end

        -- Distance you hear the TV from (adjust if needed)
        if listener:GetPos():DistToSqr(tv:GetPos()) <= (600 * 600) then
            return true, true
            -- first true  = allow voice
            -- second true = 3D positional audio (sounds like TV)
        end
    end
end)
