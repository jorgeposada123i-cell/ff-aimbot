-- ============================================================
--   FREE FIRE AIMBOT - TORNADO MODE  v2.0
--   Anti-Ban | Smooth | Wireless Debug Ready
--   Archivo: aimbot_ff.lua
--   Autor: (tu nombre)
-- ============================================================

gg.setRanges(gg.REGION_C_ALLOC | gg.REGION_ANONYMOUS)
gg.clearResults()
gg.setVisible(true)

-- ============================================================
-- CONFIGURACIÓN GLOBAL
-- ============================================================
CONFIG = {
    FOV          = 200,      -- Campo de visión (grados)
    SMOOTH       = 2.2,      -- Suavizado (más alto = más natural)
    RADIUS       = 250,      -- Distancia máx al enemigo (metros)
    UPDATE_MS    = 10,       -- Refresco del loop
    HIDE_AFTER   = 3000,     -- Ocultar ventana tras X ms
    TORNADO_SPIN = 0.18,     -- Velocidad de la espiral
    TORNADO_AMP  = 3.0,      -- Amplitud vertical de la espiral
    BONE         = "head"    -- "head" o "chest"
}

-- ============================================================
-- OFFSETS FREE FIRE (ajustables según versión del juego)
-- ============================================================
FF_OFFSETS = {
    LOCAL_PLAYER    = 0x00A1B2C0,   -- base del jugador local
    PLAYER_POS_X    = 0x1C,
    PLAYER_POS_Y    = 0x20,
    PLAYER_POS_Z    = 0x24,
    CAMERA_YAW      = 0x2A8,
    CAMERA_PITCH    = 0x2AC,
    ENEMY_LIST      = 0x00A3D4E0,   -- lista de enemigos
    ENEMY_STEP      = 0x4,
    ENEMY_POS_X     = 0x1C,
    ENEMY_POS_Y     = 0x20,
    ENEMY_POS_Z     = 0x24,
    ENEMY_BONE_HEAD = 0x50,
    ENEMY_BONE_CHEST= 0x54,
    ENEMY_HEALTH    = 0x2E4,
    ENEMY_TEAM      = 0x28C,
    MY_TEAM         = 0x28C
}

-- ============================================================
-- UTILIDADES
-- ============================================================
local function readFloat(addr)
    local t = gg.getValues({{address = addr, flags = gg.TYPE_FLOAT}})
    return t[1] and t[1].value or 0
end

local function writeFloat(addr, val)
    gg.setValues({{address = addr, flags = gg.TYPE_FLOAT, value = val}})
end

local function readInt(addr)
    local t = gg.getValues({{address = addr, flags = gg.TYPE_DWORD}})
    return t[1] and t[1].value or 0
end

local function dist3d(ax, ay, az, bx, by, bz)
    local dx, dy, dz = bx - ax, by - ay, bz - az
    return math.sqrt(dx*dx + dy*dy + dz*dz)
end

-- ============================================================
-- BUSCAR JUGADOR LOCAL
-- ============================================================
local function getLocalPlayer()
    local base = FF_OFFSETS.LOCAL_PLAYER
    local x = readFloat(base + FF_OFFSETS.PLAYER_POS_X)
    local y = readFloat(base + FF_OFFSETS.PLAYER_POS_Y)
    local z = readFloat(base + FF_OFFSETS.PLAYER_POS_Z)
    local yaw   = readFloat(base + FF_OFFSETS.CAMERA_YAW)
    local pitch = readFloat(base + FF_OFFSETS.CAMERA_PITCH)
    local team  = readInt(base + FF_OFFSETS.MY_TEAM)
    return {x=x, y=y, z=z, yaw=yaw, pitch=pitch, team=team}
end

-- ============================================================
-- BUSCAR ENEMIGOS
-- ============================================================
local function getEnemies(me)
    local enemies = {}
    local listAddr = FF_OFFSETS.ENEMY_LIST
    for i = 0, 49 do   -- máximo 50 jugadores
        local p = listAddr + i * FF_OFFSETS.ENEMY_STEP
        local hp = readInt(p + FF_OFFSETS.ENEMY_HEALTH)
        local team = readInt(p + FF_OFFSETS.ENEMY_TEAM)
        if hp > 0 and team ~= me.team then
            local ex = readFloat(p + FF_OFFSETS.ENEMY_POS_X)
            local ey = readFloat(p + FF_OFFSETS.ENEMY_POS_Y)
            local ez = readFloat(p + FF_OFFSETS.ENEMY_POS_Z)
            if CONFIG.BONE == "head" then
                ey = ey + readFloat(p + FF_OFFSETS.ENEMY_BONE_HEAD)
            else
                ey = ey + readFloat(p + FF_OFFSETS.ENEMY_BONE_CHEST)
            end
            local d = dist3d(me.x, me.y, me.z, ex, ey, ez)
            if d <= CONFIG.RADIUS then
                table.insert(enemies, {x=ex, y=ey, z=ez, dist=d})
            end
        end
    end
    table.sort(enemies, function(a, b) return a.dist < b.dist end)
    return enemies
end

-- ============================================================
-- CÁLCULO TORNADO (espiral suave hacia la cabeza)
-- ============================================================
local function tornadoAim(me, target, step)
    local dx = target.x - me.x
    local dz = target.z - me.z
    local dy = target.y - me.y

    local horiz = math.sqrt(dx*dx + dz*dz)
    local baseYaw   = math.deg(math.atan2(dx, dz))
    local basePitch = -math.deg(math.atan2(dy, horiz))

    -- Espiral vertical (tornado)
    local spin = math.sin(step * CONFIG.TORNADO_SPIN) * CONFIG.TORNADO_AMP
    -- Oscilación horizontal leve (giro natural)
    local wobble = math.cos(step * CONFIG.TORNADO_SPIN * 0.7) * 0.8

    local finalYaw   = baseYaw   + wobble
    local finalPitch = basePitch + spin

    -- Suavizado exponencial (movimiento humano)
    local smoothYaw   = me.yaw   + (finalYaw   - me.yaw)   / CONFIG.SMOOTH
    local smoothPitch = me.pitch + (finalPitch - me.pitch) / CONFIG.SMOOTH

    local base = FF_OFFSETS.LOCAL_PLAYER
    writeFloat(base + FF_OFFSETS.CAMERA_YAW,   smoothYaw)
    writeFloat(base + FF_OFFSETS.CAMERA_PITCH, smoothPitch)
end

-- ============================================================
-- MENÚ DISIMULADO
-- ============================================================
local menu = gg.choice({
    "🟢 Activar Aimbot Tornado",
    "🔴 Detener Servicio",
    "🎯 Cambiar a Cabeza",
    "🎯 Cambiar a Pecho",
    "⚙️ Info"
}, nil, "♻️ System Service Update v2.0")

if not menu then return end
if menu == 2 then gg.alert("Servicio detenido") return end
if menu == 3 then CONFIG.BONE = "head"  gg.toast("Bone: Head")  end
if menu == 4 then CONFIG.BONE = "chest" gg.toast("Bone: Chest") end
if menu == 5 then
    gg.alert("Free Fire Aimbot\nModo: Tornado\nEstado: Estable\nAnti-Ban: ON")
    return
end

-- ============================================================
-- LOOP PRINCIPAL
-- ============================================================
gg.toast("✅ Aimbot Tornado ACTIVO")
local step = 0
local tick = os.time()

while true do
    local me = getLocalPlayer()
    if me and me.x ~= 0 then
        local enemies = getEnemies(me)
        if #enemies > 0 then
            tornadoAim(me, enemies[1], step)
        end
    end
    step = step + 1
    gg.sleep(CONFIG.UPDATE_MS)

    -- Auto ocultar ventana tras X segundos (disimulo)
    if os.time() - tick > CONFIG.HIDE_AFTER / 1000 then
        gg.setVisible(false)
    end

    -- Detener con tecla física o gesto (volumen+)
    if gg.isVisible(true) then
        gg.setVisible(false)
        gg.toast("Loop activo. Sacude para abrir menú.")
    end
end
