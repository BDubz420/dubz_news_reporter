include("shared.lua")

-- =============================
-- Render target setup
-- =============================
local RT_SIZE = 1024

function ENT:Initialize()
    self.RTName = "NewsTV_RT_" .. self:EntIndex()
    self.RenderTarget = GetRenderTarget(self.RTName, RT_SIZE, RT_SIZE)

    self.TVMaterial = CreateMaterial(
        "NewsTV_Mat_" .. self:EntIndex(),
        "UnlitGeneric",
        {
            ["$basetexture"] = self.RTName,
            ["$vertexcolor"] = "1",
            ["$vertexalpha"] = "1"
        }
    )

    self.SelectedIndex = 1
end

-- =============================
-- Find broadcasting players
-- =============================
local function GetBroadcasters()
    local list = {}

    for _, ply in ipairs(player.GetAll()) do
        local wep = ply:GetActiveWeapon()
        if not IsValid(wep) then continue end
        if wep:GetClass() ~= "weapon_newscamera" then continue end
        if not wep:GetBroadcasting() then continue end

        table.insert(list, ply)
    end

    return list
end

-- =============================
-- Render cameraman POV
-- =============================
function ENT:RenderCameraView(ply)
    if not IsValid(ply) then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return end

    local view = {}
    view.origin = ply:EyePos()
    view.angles = ply:EyeAngles()
    view.fov = LocalPlayer():GetFOV() / math.max(wep:GetZoomMul(), 1)
    view.drawviewmodel = false
    view.drawhud = false

    render.PushRenderTarget(self.RenderTarget)
    render.Clear(0, 0, 0, 255, true, true)

    render.RenderView(view)

    render.PopRenderTarget()
end

-- =============================
-- Think loop
-- =============================
function ENT:Think()
    local broadcasters = GetBroadcasters()

    if #broadcasters == 0 then return end

    -- Clamp selected index
    self.SelectedIndex = math.Clamp(self.SelectedIndex or 1, 1, #broadcasters)

    local ply = broadcasters[self.SelectedIndex]
    self:RenderCameraView(ply)
end

-- =============================
-- Draw TV with live feed
-- =============================
function ENT:Draw()
    self:DrawModel()

    if not self.TVMaterial then return end

    local pos = self:GetPos()
    local ang = self:GetAngles()

    -- Adjust these per TV model
    local screenPos =
        pos
        + ang:Forward() * 6.2
        + ang:Up() * 35.5
        + ang:Right() * 15

    local screenAng = ang
    screenAng:RotateAroundAxis(screenAng:Up(), 90)
    screenAng:RotateAroundAxis(screenAng:Forward(), 90)

    cam.Start3D2D(screenPos, screenAng, 0.065)
        surface.SetMaterial(self.TVMaterial)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(-200, 0, 862, 512)

        if #GetBroadcasters() == 0 then
            draw.SimpleText(
                "NO SIGNAL",
                "DermaLarge",
                256,
                256,
                Color(255, 80, 80),
                TEXT_ALIGN_CENTER,
                TEXT_ALIGN_CENTER
            )
        end
    cam.End3D2D()
end
