include("shared.lua")

local RT_SIZE = 1024

function ENT:Initialize()
    self.RTName = "NewsTV_RT_" .. self:EntIndex()
    self.RenderTarget = GetRenderTarget(self.RTName, RT_SIZE, RT_SIZE)

    self.TVMaterial = CreateMaterial(
        "NewsTV_Mat_" .. self:EntIndex(),
        "UnlitGeneric",
        {
            ["$basetexture"] = self.RTName,
            --["$vertexcolor"] = "1",
            --["$vertexalpha"] = "1"
        }
    )

    self.SelectedIndex = 1
    self.HasLiveFeed = false

    -- Start black
    render.PushRenderTarget(self.RenderTarget)
        render.Clear(0, 0, 0, 255, true, true)
    render.PopRenderTarget()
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
-- Render cameraman POV (EXACT EXPOSURE MATCH)
-- =============================
function ENT:RenderCameraView(ply)
    if not IsValid(ply) then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return end

    render.PushRenderTarget(self.RenderTarget)

        -- Clear to black
        render.Clear(0, 0, 0, 255, true, true)

        -- 🔑 Correct HDR → LDR conversion (scoped)
        render.SetToneMappingScaleLinear(Vector(1, 1, 1))

        local ang = ply:EyeAngles()
        local pos = ply:EyePos()
            + ang:Forward() * 18   -- forward (main fix)
            + ang:Right()   * 6    -- shoulder offset
            + ang:Up()      * -6   -- slightly lower

        render.RenderView({
            origin = ply:EyePos(),
            angles = ply:EyeAngles(),
            fov = ply:GetFOV() / math.max(wep:GetZoomMul(), 1),
            drawviewmodel = false,
            drawhud = false
        })

        -- Restore engine state
        render.SetToneMappingScaleLinear(Vector(0, 0, 0))

    render.PopRenderTarget()
end

-- =============================
-- Think (state control)
-- =============================
function ENT:Think()
    local broadcasters = GetBroadcasters()

    if #broadcasters == 0 then
        if self.HasLiveFeed then
            render.PushRenderTarget(self.RenderTarget)
                render.Clear(0, 0, 0, 255, true, true)
            render.PopRenderTarget()
        end

        self.HasLiveFeed = false
        return
    end

    self.SelectedIndex = math.Clamp(self.SelectedIndex or 1, 1, #broadcasters)
    self.HasLiveFeed = true
    self:RenderCameraView(broadcasters[self.SelectedIndex])
end

-- =============================
-- Draw TV + LIVE BUG
-- =============================
function ENT:Draw()
    self:DrawModel()
    if not self.TVMaterial then return end

    local pos = self:GetPos()
    local ang = self:GetAngles()

    local screenPos =
        pos
        + ang:Forward() * 6.2
        + ang:Up() * 35.5
        + ang:Right() * 15

    local screenAng = ang
    screenAng:RotateAroundAxis(screenAng:Up(), 90)
    screenAng:RotateAroundAxis(screenAng:Forward(), 90)

    cam.Start3D2D(screenPos, screenAng, 0.065)

        -- Video feed
        surface.SetMaterial(self.TVMaterial)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(-200, 0, 862, 512)

        if self.HasLiveFeed then
            -- 🔴 LIVE bug (top-left)
            draw.SimpleText(
                "LIVE",
                "DermaLarge",
                -185,
                10,
                Color(220, 40, 40),
                TEXT_ALIGN_LEFT,
                TEXT_ALIGN_TOP
            )
        else
            -- No signal screen
            draw.SimpleText(
                "NO SIGNAL",
                "DermaLarge",
                231,
                256,
                Color(255, 80, 80),
                TEXT_ALIGN_CENTER,
                TEXT_ALIGN_CENTER
            )
        end

    cam.End3D2D()
end
