# Patrones listos para usar

Fragmentos probados estructuralmente con `tools/check_lua.py`. Supone que ya existen `Players`, `LocalPlayer`, `TweenService`, `RunService`, `Maid`, `State` y `Features` (la plantilla `hub-ui-template.lua` los define).

**Nombres de carpetas, NPCs, remotes e islas dependen del juego: confírmalos en la web (paso 2 de la skill). Nunca los inventes.**

## 1. Personaje seguro (el personaje renace: consulta siempre en el momento)

```lua
local function getRoot()
    local character = LocalPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid()
    local character = LocalPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function isAlive()
    local hum = getHumanoid()
    return hum ~= nil and hum.Health > 0
end
```

## 2. Teleport suave con Tween (evita el "rubber-banding" de los teletransportes bruscos)

```lua
local function tweenTo(targetCFrame, speed)
    local root = getRoot()
    if not root then
        return false
    end
    local distance = (root.Position - targetCFrame.Position).Magnitude
    local duration = math.max(distance / speed, 0.05)
    local info = TweenInfo.new(duration, Enum.EasingStyle.Linear)
    local tw = TweenService:Create(root, info, { CFrame = targetCFrame })
    tw:Play()
    local startedAt = os.clock()
    while tw.PlaybackState == Enum.PlaybackState.Playing do
        if not State.Running or os.clock() - startedAt > duration + 2 then
            tw:Cancel()
            return false
        end
        task.wait()
    end
    return true
end
```

## 3. Objetivo vivo más cercano

```lua
local function nearestTarget(container, maxDistance)
    local root = getRoot()
    if not root or not container then
        return nil
    end
    local best = nil
    local bestDistance = maxDistance or math.huge
    for _, model in ipairs(container:GetChildren()) do
        local hum = model:FindFirstChildOfClass("Humanoid")
        local part = model:FindFirstChild("HumanoidRootPart")
        if hum and part and hum.Health > 0 then
            local distance = (part.Position - root.Position).Magnitude
            if distance < bestDistance then
                best = model
                bestDistance = distance
            end
        end
    end
    return best
end
```

## 4. Bucle de farmeo controlado por un interruptor

```lua
task.spawn(function()
    while State.Running do
        if Features.AutoFarm and isAlive() then
            local folder = workspace:FindFirstChild("NOMBRE_DE_LA_CARPETA")
            local target = nearestTarget(folder, 500)
            if target then
                -- 1) acercarse con tweenTo(...)  2) atacar con la forma que use el juego
            end
        end
        task.wait(0.15)
    end
end)
```
Reglas: salir de la vuelta si falta personaje u objetivo; no atacar en el mismo `task.wait()` sin pausa; comprobar `Features.AutoFarm` en **cada** vuelta para que el interruptor apague el bucle de inmediato.

## 5. Llamar a un remote sin que un error rompa el script

```lua
local function fireRemote(remote, ...)
    if typeof(remote) ~= "Instance" then
        return false
    end
    local args = table.pack(...)
    local ok, err = pcall(function()
        if remote:IsA("RemoteEvent") then
            remote:FireServer(table.unpack(args, 1, args.n))
        elseif remote:IsA("RemoteFunction") then
            remote:InvokeServer(table.unpack(args, 1, args.n))
        end
    end)
    if not ok then
        warn("Fallo al llamar al remote: " .. tostring(err))
    end
    return ok
end
```
Los argumentos que espera cada remote los define el juego: confírmalos antes (busca "<juego> remote <acción>"). Para localizar un remote sin adivinar: `ReplicatedStorage:WaitForChild("NombreConfirmado", 10)`.

## 6. Reaparición: reaplicar lo que dependa del personaje

```lua
Maid:Give(LocalPlayer.CharacterAdded:Connect(function(character)
    local hum = character:WaitForChild("Humanoid", 10)
    local root = character:WaitForChild("HumanoidRootPart", 10)
    if not hum or not root then
        return
    end
    -- reaplicar aquí lo que dependa del personaje
end))
```

## 7. Cada frame o cada X segundos

```lua
-- Cada frame: solo para movimiento o animación suave
Maid:Give(RunService.Heartbeat:Connect(function(dt)
    -- trabajo muy ligero
end))

-- Cada X segundos: ataques, comprobaciones, búsquedas
task.spawn(function()
    while State.Running do
        -- trabajo
        task.wait(0.2)
    end
end)
```

## 8. Descargar y ejecutar código externo (solo si el usuario lo pide y ve la URL)

```lua
local function runRemote(url)
    local ok, source = pcall(function()
        return game:HttpGet(url)
    end)
    if not ok or type(source) ~= "string" or #source == 0 then
        return false, "no se pudo descargar"
    end
    local compiled, compileError = loadstring(source)
    if not compiled then
        return false, compileError
    end
    return pcall(compiled)
end
```
Muestra siempre la URL al usuario antes de ejecutarla y no cargues nada de fuentes que no hayas podido revisar (ver `safety.md`).
