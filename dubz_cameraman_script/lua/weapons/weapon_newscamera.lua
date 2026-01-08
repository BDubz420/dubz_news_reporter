AddCSLuaFile()

SWEP.PrintName = "News Camera"
SWEP.Author = "You"
SWEP.Instructions = "LMB: Toggle Broadcast\nRMB: Zoom\nReload: Toggle 3rd person view"
SWEP.Category = "News"

SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.UseHands = true

SWEP.ViewModelFOV = 58
SWEP.ViewModelFlip = false
SWEP.ViewModel = "models/dav0r/camera.mdl"      -- common camera viewmodel
SWEP.WorldModel = "models/dav0r/camera.mdl"         -- common camera worldmodel
SWEP.HoldType = "crossbow"

SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"

-- ====== Networking / State ======
function SWEP:SetupDataTables()
    self:NetworkVar("Bool", 0, "Broadcasting")
    self:NetworkVar("Float", 0, "ZoomMul") -- 1.0 = normal, higher = zoom
    if SERVER then
        self:SetBroadcasting(false)
        self:SetZoomMul(1.0)
    end
end

-- ====== Basic SWEP Lifecycle ======
function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
end

function SWEP:Deploy()
    if SERVER then
        self:SetZoomMul(1.0)
    end
    return true
end

function SWEP:Holster()
    if SERVER then
        self:SetBroadcasting(false)
        self:SetZoomMul(1.0)
    end
    if CLIENT then
        self._thirdPerson = false
    end
    return true
end

function SWEP:OnRemove()
    if SERVER then
        self:SetBroadcasting(false)
    end
end

-- ====== Controls ======
function SWEP:PrimaryAttack()
    if not IsFirstTimePredicted() then return end
    self:SetNextPrimaryFire(CurTime() + 0.25)

    if SERVER then
        self:SetBroadcasting(not self:GetBroadcasting())
        self:GetOwner():EmitSound("buttons/button14.wav", 60, self:GetBroadcasting() and 110 or 95)
    end
end

function SWEP:SecondaryAttack()
    -- hold RMB to zoom (client feel + server value)
    self:SetNextSecondaryFire(CurTime() + 0.01)
end

function SWEP:Reload()
    if not IsFirstTimePredicted() then return end
    if CLIENT then
        self._thirdPerson = not self._thirdPerson
        surface.PlaySound("buttons/button15.wav")
    end
end

function SWEP:Think()
    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    -- Zoom behavior: hold RMB to zoom in
    local wantsZoom = ply:KeyDown(IN_ATTACK2)
    local target = wantsZoom and 2.0 or 1.0

    if SERVER then
        local cur = self:GetZoomMul()
        local new = Lerp(FrameTime() * 10, cur, target)
        self:SetZoomMul(new)
    end
end

-- ====== Zoomed FOV (client-side) ======
if CLIENT then
    function SWEP:TranslateFOV(fov)
        local z = self:GetZoomMul()
        -- higher ZoomMul => smaller FOV
        return fov / math.max(z, 1.0)
    end
end

-- ============================================================
--  WORLD MODEL: Shoulder-mounted camera like a news cameraman
-- ============================================================
SWEP.WMOffset = {
    pos = Vector(6.7, -2.2, -9.0),    -- forward, right, up relative to bone
    ang = Angle(9, 5, 180),         -- rotate model to sit correctly
    bone = "ValveBiped.Bip01_R_Hand"
}

local function GetBoneMatrixSafe(ent, boneName)
    local bone = ent:LookupBone(boneName or "")
    if not bone then return nil end
    local m = ent:GetBoneMatrix(bone)
    return m
end

function SWEP:DrawWorldModel()
    local owner = self:GetOwner()
    if not IsValid(owner) then
        self:DrawModel()
        return
    end

    -- Attach to right hand bone, then offset so it sits on shoulder
    local m = GetBoneMatrixSafe(owner, self.WMOffset.bone)
    if not m then
        self:DrawModel()
        return
    end

    local pos = m:GetTranslation()
    local ang = m:GetAngles()

    -- Apply offset in the hand's local space
    pos = pos
        + ang:Forward() * self.WMOffset.pos.x
        + ang:Right()   * self.WMOffset.pos.y
        + ang:Up()      * self.WMOffset.pos.z

    ang:RotateAroundAxis(ang:Up(), self.WMOffset.ang.y)
    ang:RotateAroundAxis(ang:Right(), self.WMOffset.ang.p)
    ang:RotateAroundAxis(ang:Forward(), self.WMOffset.ang.r)

    self:SetRenderOrigin(pos)
    self:SetRenderAngles(ang)
    self:DrawModel()
end

-- ============================================================
--  First Person Camera Alignment
-- ============================================================

if CLIENT then
    -- Viewmodel offset (left / right / up / forward)
    SWEP.VMOffsetPos = Vector(14, 9, -2) -- X = forward, Y = left/right, Z = up
    SWEP.VMOffsetAng = Angle(0, 0, 0)

    function SWEP:GetViewModelPosition(pos, ang)
        -- Move left/right
        pos = pos
            + ang:Right()   * self.VMOffsetPos.y
            + ang:Forward() * self.VMOffsetPos.x
            + ang:Up()      * self.VMOffsetPos.z

        ang:RotateAroundAxis(ang:Right(),   self.VMOffsetAng.p)
        ang:RotateAroundAxis(ang:Up(),      self.VMOffsetAng.y)
        ang:RotateAroundAxis(ang:Forward(), self.VMOffsetAng.r)

        return pos, ang
    end
end


-- ============================================================
--  Third person toggle (client): simple shoulder cam
-- ============================================================
if CLIENT then
    hook.Add("CalcView", "NewsCameraSWEP_ThirdPerson", function(ply, origin, angles, fov)
        local wep = ply:GetActiveWeapon()
        if not IsValid(wep) then return end
        if wep:GetClass() ~= "weapon_newscamera" then return end
        if not wep._thirdPerson then return end

        local dist = 90
        local up = 10
        local right = 18

        local view = {}
        view.origin = origin
            - angles:Forward() * dist
            + angles:Up() * up
            + angles:Right() * right
        view.angles = angles
        view.fov = fov
        view.drawviewer = true
        return view
    end)

    -- Little HUD indicator for broadcast status
    hook.Add("HUDPaint", "NewsCameraSWEP_HUD", function()
        local ply = LocalPlayer()
        local wep = IsValid(ply) and ply:GetActiveWeapon() or nil
        if not IsValid(wep) then return end
        if wep:GetClass() ~= "weapon_newscamera" then return end

        local on = wep:GetBroadcasting()
        local txt = on and "BROADCAST: LIVE" or "BROADCAST: OFF"
        local w, h = ScrW(), ScrH()

        surface.SetFont("DermaLarge")
        local tw, th = surface.GetTextSize(txt)

        draw.RoundedBox(8, (w - tw) / 2 - 16, h - th - 40, tw + 32, th + 14, Color(0, 0, 0, 160))
        draw.SimpleText(txt, "DermaLarge", w / 2, h - th - 33, on and Color(255, 80, 80) or Color(220, 220, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end)
end
