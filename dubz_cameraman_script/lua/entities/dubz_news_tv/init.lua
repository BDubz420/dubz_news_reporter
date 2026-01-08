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
