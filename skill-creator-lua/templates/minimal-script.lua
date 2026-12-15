--[[
    Skill-creator-lua - Plantilla minima (SIN interfaz) para Delta

    Sirve para scripts de un solo proposito: un bucle, una accion repetida, un aviso.
    Incluye lo imprescindible:
      - anti doble ejecucion
      - bucle con bandera y espera (nunca congela el juego)
      - cada ciclo dentro de pcall (un error no mata el script)
      - funcion Stop() para detenerlo desde Delta:  getgenv().SCL_MINI.Stop()
]]

local function getEnv()
    local ok, env = pcall(function()
        return getgenv()
    end)
    if ok and type(env) == "table" then
        return env
    end
    return _G
end

local ENV = getEnv()
if type(ENV.SCL_MINI) == "table" and type(ENV.SCL_MINI.Stop) == "function" then
    pcall(ENV.SCL_MINI.Stop)
end

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

-- CONFIGURACION
local CONFIG = {
    Name = "Mini",
    Interval = 0.5,   -- segundos entre ciclos (nunca menos de 0.1 salvo que sepas por que)
}

local State = { Running = true }
local connections = {}

local function getRoot()
    local character = LocalPlayer.Character
    if not character then
        return nil
    end
    return character:FindFirstChild("HumanoidRootPart")
end

-- TU LOGICA: se ejecuta una vez por ciclo. Devuelve sin hacer nada si falta algo.
local function step()
    local root = getRoot()
    if not root then
        return
    end
    -- ejemplo: print("Posicion:", root.Position)
end

task.spawn(function()
    while State.Running do
        local ok, err = pcall(step)
        if not ok then
            warn("[" .. CONFIG.Name .. "] Error en el ciclo: " .. tostring(err))
        end
        task.wait(CONFIG.Interval)
    end
end)

local Mini = {}
function Mini.Stop()
    State.Running = false
    for _, connection in ipairs(connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end
    connections = {}
    if ENV.SCL_MINI == Mini then
        ENV.SCL_MINI = nil
    end
end
ENV.SCL_MINI = Mini

print("[" .. CONFIG.Name .. "] iniciado. Para detenerlo: getgenv().SCL_MINI.Stop()")
