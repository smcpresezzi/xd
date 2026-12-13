local Sources={
UI=[====[

return function(context)
    local config=context.Config
    local state=context.State
    local library=assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/lofaif1234/axisui/main/source/library.lua")))()
    state.Library=library
    local playerGui=game:GetService("Players").LocalPlayer.PlayerGui
    local input=game:GetService("UserInputService")
    local runService=game:GetService("RunService")
    local mouseBehavior=input.MouseBehavior
    local mouseIcon=input.MouseIconEnabled
    library.Holder.Instance.Parent=playerGui
    library.UnusedHolder.Instance.Parent=playerGui
    local logo=library.Folders.Assets.."/axis-logo.png"
    if not isfile(logo)then writefile(logo,game:HttpGet("https://raw.githubusercontent.com/lofaif1234/axisui/main/assets/axis-logo.png"))end
    library.MenuKeybind=tostring(Enum.KeyCode.RightShift)
    local window=library:Window({Name="",SubName="",Logo=getcustomasset(logo),Wordmark=true,GameName="Rob Rush"})
    local previousBehavior=mouseBehavior
    local previousIcon=mouseIcon
    local function syncMouse()
        if window.IsOpen then
            if previousBehavior==nil then
                previousBehavior=input.MouseBehavior
                previousIcon=input.MouseIconEnabled
            end
            input.MouseBehavior=Enum.MouseBehavior.Default
            input.MouseIconEnabled=true
        elseif previousBehavior~=nil then
            if input.MouseBehavior==Enum.MouseBehavior.Default then input.MouseBehavior=previousBehavior end
            if input.MouseIconEnabled then input.MouseIconEnabled=previousIcon end
            previousBehavior=nil
            previousIcon=nil
        end
    end
    local nativeSetOpen=window.SetOpen
    function window:SetOpen(value)
        nativeSetOpen(self,value)
        syncMouse()
    end
    syncMouse()
    runService:BindToRenderStep("AxisRobRushMouseUnlock",Enum.RenderPriority.Camera.Value+1,syncMouse)
    state.MouseUnlockCleanup=function()
        runService:UnbindFromRenderStep("AxisRobRushMouseUnlock")
        window.IsOpen=false
        syncMouse()
    end
    local controls={}
    local bindsReady=false
    local refreshVisibility=function()end
    local bound={SilentAim=true,Aimbot=true,Triggerbot=true,KillAura=true,MeleeAura=true,HitboxExpander=true,AntiAim=true,Desync=true,AutoFarm=true,Fly=true,Noclip=true,SpeedBoost=true,VehicleFly=true}
    local function toggle(section,key,name,color)
        local bind
        local control=section:Toggle({Name=name,Flag="RR_"..key,Default=config[key],Callback=function(value)
            context.Set(key,value)
            if bind then
                bind.Toggled=value
                local flag=library.Flags["RR_"..key.."Key"]
                if type(flag)=="table"then flag.Toggled=value end
            end
            refreshVisibility()
        end})
        controls[key]=control
        if bound[key]then
            bind=control:GetBind({Flag="RR_"..key.."Key",Default=Enum.KeyCode.Backspace,Mode="Toggle",Callback=function(value)
                if bindsReady and not library.RestoringConfig then control:Set(value)end
            end})
            bind.Toggled=config[key]
        end
        if color then control:Colorpicker({Flag="RR_"..color,Default=config[color],Alpha=1,Callback=function(value)config[color]=value end})end
        return control
    end
    local function slider(section,key,name,minimum,maximum,step)
        local control=section:Slider({Name=name,Flag="RR_"..key,Default=config[key],Min=minimum,Max=maximum,Decimals=step or 1,Callback=function(value)context.Set(key,value)refreshVisibility()end})
        controls[key]=control
    end
    local function dropdown(section,key,name,items)
        local control=section:Dropdown({Name=name,Flag="RR_"..key,Default=config[key],Items=items,Callback=function(value)context.Set(key,value)refreshVisibility()end})
        controls[key]=control
    end
    local function multi(section,key,name,items)
        local control=section:Dropdown({Name=name,Flag="RR_"..key,Default=config[key],Items=items,Multi=true,
            Callback=function(value)context.Set(key,table.clone(value))end})
        controls[key]=control
    end
    local combat=window:Page({Name="Combat",Icon="134242818164054"})
    local silent=combat:Section({Name="Silent aim",Side=1})
    toggle(silent,"SilentAim","Silent aim")
    toggle(silent,"AutoShoot","Auto shoot")
    toggle(silent,"SilentFOV","Use FOV")
    dropdown(silent,"SilentPart","Aim part",{"Head","UpperTorso","LowerTorso","HumanoidRootPart"})
    slider(silent,"HitChance","Hit chance",0,100,1)
    slider(silent,"SilentDistance","Maximum distance",25,1500,25)
    toggle(silent,"SilentTeam","Team check")
    toggle(silent,"SilentWall","Wall check")
    toggle(silent,"SilentAlive","Alive check")
    toggle(silent,"SilentDowned","Downed check")
    local aim=combat:Section({Name="Aimbot",Side=2})
    toggle(aim,"Aimbot","Aimbot")
    toggle(aim,"AimAlways","Always aim")
    toggle(aim,"AimFOV","Use FOV")
    dropdown(aim,"AimPart","Aim part",{"Head","UpperTorso","LowerTorso","HumanoidRootPart"})
    slider(aim,"AimDistance","Maximum distance",25,1500,25)
    slider(aim,"AimStrength","Strength",0.1,10,0.1)
    slider(aim,"AimSpeed","Speed",0.1,5,0.1)
    slider(aim,"AimSmoothing","Smoothing",0.02,1,0.01)
    toggle(aim,"AimTeam","Team check")
    toggle(aim,"AimWall","Wall check")
    toggle(aim,"AimAlive","Alive check")
    toggle(aim,"AimDowned","Downed check")
    local trigger=combat:Section({Name="Triggerbot",Side=1})
    toggle(trigger,"Triggerbot","Triggerbot")
    toggle(trigger,"TriggerFOV","Use FOV")
    dropdown(trigger,"TriggerPart","Aim part",{"Head","UpperTorso","LowerTorso","HumanoidRootPart"})
    slider(trigger,"TriggerReaction","Reaction",0,0.5,0.01)
    toggle(trigger,"TriggerTeam","Team check")
    toggle(trigger,"TriggerWall","Wall check")
    toggle(trigger,"TriggerAlive","Alive check")
    toggle(trigger,"TriggerDowned","Downed check")
    local targeting=combat:Section({Name="Targeting",Side=2})
    slider(targeting,"Radius","FOV radius",20,500,5)
    slider(targeting,"Prediction","Velocity prediction",0,0.25,0.005)
    local weapon=window:Page({Name="Weapons",Icon="7734053495"})
    local aura=weapon:Section({Name="Kill aura",Side=1})
    toggle(aura,"KillAura","Kill aura")
    slider(aura,"AuraRange","Range",10,650,5)
    dropdown(aura,"AuraPart","Aim part",{"Head","UpperTorso","LowerTorso","HumanoidRootPart"})
    toggle(aura,"AuraTeam","Team check")
    toggle(aura,"AuraWall","Wall check")
    toggle(aura,"AuraAlive","Alive check")
    toggle(aura,"AuraDowned","Downed check")
    local melee=weapon:Section({Name="Melee aura",Side=1})
    toggle(melee,"MeleeAura","Melee aura")
    slider(melee,"MeleeRange","Range",1,12,0.5)
    toggle(melee,"FaceTarget","Face target")
    toggle(melee,"MeleeTeam","Team check")
    toggle(melee,"MeleeAlive","Alive check")
    local mods=weapon:Section({Name="Gun modifications",Side=2})
    toggle(mods,"NoRecoil","No recoil")
    toggle(mods,"NoSpread","No spread")
    toggle(mods,"NoSway","No sway")
    toggle(mods,"InstantEquip","Instant equip")
    toggle(mods,"FireRate","Fire rate")
    slider(mods,"FireMultiplier","Fire rate multiplier",1,3,0.1)
    toggle(mods,"PunchSpeed","Punch speed")
    slider(mods,"PunchMultiplier","Punch speed multiplier",1,3,0.1)
    local hitbox=weapon:Section({Name="Hitbox expander",Side=2})
    toggle(hitbox,"HitboxExpander","Hitbox expander")
    dropdown(hitbox,"HitboxPart","Hitbox",{"Head","UpperTorso","LowerTorso","HumanoidRootPart"})
    slider(hitbox,"HitboxSize","Size",1,15,0.5)
    slider(hitbox,"HitboxTransparency","Transparency",0,1,0.05)
    toggle(hitbox,"HitboxTeam","Team check")
    local movement=window:Page({Name="Movement",Icon="7734051052"})
    local move=movement:Section({Name="Character",Side=1})
    toggle(move,"SpeedBoost","Speed boost")
    slider(move,"WalkSpeed","Speed",8,60,1)
    toggle(move,"Fly","Fly")
    slider(move,"FlySpeed","Fly speed",10,150,5)
    toggle(move,"Noclip","Noclip")
    toggle(move,"InfiniteJump","Infinite jump")
    local down=movement:Section({Name="Knockdown",Side=2})
    toggle(down,"FastCrawl","Fast crawl")
    slider(down,"CrawlSpeed","Crawl speed",2,25,1)
    toggle(down,"AutoRespawn","Auto respawn")
    local aa=movement:Section({Name="Anti aim",Side=2})
    toggle(aa,"AntiAim","Anti aim")
    dropdown(aa,"AAYaw","Yaw",{"Backward","Spin","Jitter"})
    slider(aa,"AASpeed","Spin speed",20,720,10)
    slider(aa,"AAJitter","Jitter angle",10,180,5)
    toggle(aa,"Desync","Orientation desync")
    slider(aa,"DesyncAngle","Desync angle",10,180,5)
    local cars=window:Page({Name="Vehicles",Icon="7733765395"})
    local vf=cars:Section({Name="Vehicle fly",Side=1})
    toggle(vf,"VehicleFly","Vehicle fly")
    slider(vf,"VehicleFlySpeed","Fly speed",10,200,5)
    local vs=cars:Section({Name="Vehicle speed",Side=1})
    toggle(vs,"VehicleSpeed","Vehicle speed")
    slider(vs,"VehicleMultiplier","Multiplier",1,4,0.1)
    slider(vs,"VehicleCap","Speed cap",20,250,5)
    local flip=cars:Section({Name="Recovery",Side=2})
    toggle(flip,"AutoFlip","Auto flip")
    flip:Button({Name="Flip now",Callback=context.Flip})
    local farming=window:Page({Name="Autofarm",Icon="7733911828"})
    local farm=farming:Section({Name="Loot & sell",Side=1})
    toggle(farm,"AutoFarm","Loot & sell")
    toggle(farm,"RobStores","Rob stores")
    slider(farm,"SellSlots","Sell when slots used",1,40,1)
    slider(farm,"FarmRange","Search distance",50,2000,50)
    local route=farming:Section({Name="Movement",Side=2})
    toggle(route,"FarmSprint","Sprint")
    slider(route,"FarmSpeed","Sprint speed",10,40,1)
    toggle(route,"FarmStuck","Recover when stuck")
    local visuals=window:Page({Name="Visuals",Icon="100033680381365"})
    local players=visuals:Section({Name="Players",Side=1})
    toggle(players,"PlayerESP","Boxes","EnemyColor")
    toggle(players,"PlayerNames","Names","NameColor")
    toggle(players,"PlayerHealth","Health","HealthColor")
    toggle(players,"PlayerDistance","Distance","DistanceColor")
    toggle(players,"PlayerSkeletons","Skeletons","SkeletonColor")
    toggle(players,"PlayerTracers","Tracers","TracerColor")
    toggle(players,"AttackWarning","Threat highlight","WarningColor")
    toggle(players,"ShowTeammates","Show teammates","TeamColor")
    slider(players,"ESPDistance","Maximum distance",50,2000,50)
    slider(players,"ESPTextSize","Text size",10,18,1)
    slider(players,"SkeletonThickness","Skeleton thickness",1,3,0.5)
    dropdown(players,"TracerOrigin","Tracer origin",{"Bottom","Center","Top"})
    slider(players,"TracerThickness","Tracer thickness",1,3,0.5)
    slider(players,"WarningRange","Threat range",10,300,10)
    local chams=visuals:Section({Name="Chams",Side=2})
    toggle(chams,"PlayerChams","Material chams","ChamsColor")
    dropdown(chams,"ChamsMaterial","Material",{"SmoothPlastic","Plastic","Neon","ForceField","Glass","Metal","DiamondPlate","Foil","Wood","Marble","Ice","Fabric"})
    slider(chams,"ChamsTransparency","Transparency",0,0.95,0.05)
    toggle(chams,"PlayerGlow","Glow","GlowColor")
    slider(chams,"GlowIntensity","Glow intensity",0.1,1,0.05)
    toggle(chams,"PlayerShader","Shader chams","ShaderColor")
    slider(chams,"ShaderIntensity","Shader intensity",0.1,1,0.05)
    slider(chams,"ChamsDistance","Maximum distance",50,1500,50)
    local assist=visuals:Section({Name="Assists",Side=2})
    toggle(assist,"FOVCircle","FOV circle","FOVColor")
    toggle(assist,"AimMarker","Aim target","MarkerColor")
    toggle(assist,"Crosshair","Crosshair")
    slider(assist,"CrosshairSize","Crosshair size",2,10,1)
    toggle(assist,"BulletTracers","Bullet tracers","BulletColor")
    slider(assist,"TracerLifetime","Tracer lifetime",0.1,3,0.1)
    slider(assist,"TracerWidth","Tracer width",0.01,0.2,0.01)
    local world=visuals:Section({Name="World",Side=1})
    toggle(world,"LootESP","Loot labels","LootColor")
    slider(world,"LootDistance","Loot distance",25,1000,25)
    toggle(world,"VehicleESP","Vehicle labels")
    toggle(world,"CustomLighting","Custom lighting")
    slider(world,"Brightness","Brightness",0,5,0.1)
    slider(world,"ClockTime","Time of day",0,24,0.25)
    toggle(world,"RemoveFog","Remove fog")
    toggle(world,"CustomFOV","Custom FOV")
    slider(world,"FieldOfView","Field of view",50,110,1)
    local appearance=window:Page({Name="Appearance",Icon="7734056608"})
    local models=appearance:Section({Name="Custom models",Side=1})
    toggle(models,"CustomModel","Custom model")
    dropdown(models,"ModelPreset","Preset",{"Baby Sponge","Triple T","Mega Skipper","Chunky Triple T","Mama Coco Suit","Mini Cristiano Ronaldo","Hulk","Terence Bird","Snow Leopard Mei Mei","Little Kitten"})
    library:CreateSettingsPage(window)
    local nativeUnload=library.Unload
    state.NativeUnload=nativeUnload
    function library:Unload()if state.Alive then context.Unload()else nativeUnload(self)end end
    local blockers={}
    local function update(gui,button)if button.Parent then button.Modal=gui.Enabled and window.IsOpen end end
    for _,gui in ipairs(playerGui:GetDescendants())do
        if gui:IsA("ScreenGui")and gui.Name=="AxisBindModal"then
            local button=gui:FindFirstChild("Backdrop")
            if button then blockers[gui]=button context.Connect(gui:GetPropertyChangedSignal("Enabled"),function()update(gui,button)end)update(gui,button)end
        end
    end
    context.Connect(window.Items.MainFrame.Instance:GetPropertyChangedSignal("Visible"),function()for gui,button in pairs(blockers)do update(gui,button)end end)
    window:Init()
    library:StartAutosave()
    bindsReady=true
    library.MenuKeybind=tostring(Enum.KeyCode.RightShift)
    return {Library=library,Window=window,Controls=controls,NativeUnload=nativeUnload}
end

]====],
PlayerVisuals=[====[

return function(context)
    local config=context.Config
    local state=context.State
    local overlay=context.Overlay
    local create=context.Create
    local materialChams=assert(loadstring(context.Chams))()
    local entries={}
    local links={{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
        {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},
        {"LeftLowerLeg","LeftFoot"},{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
        {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"}}
    local function line()
        return create("Frame",{BorderSizePixel=0,BackgroundColor3=config.SkeletonColor,AnchorPoint=Vector2.new(.5,.5),Visible=false,ZIndex=3},overlay)
    end
    local function drawLine(frame,a,b,color,thickness)
        local delta=b-a
        frame.Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2)
        frame.Size=UDim2.fromOffset(delta.Magnitude,thickness)
        frame.Rotation=math.deg(math.atan2(delta.Y,delta.X))
        frame.BackgroundColor3=color frame.Visible=true
    end
    local function text()
        return create("TextLabel",{BackgroundTransparency=1,BorderSizePixel=0,Font=Enum.Font.GothamMedium,TextSize=config.ESPTextSize,TextColor3=Color3.new(1,1,1),
            TextStrokeTransparency=.25,TextStrokeColor3=Color3.new(0,0,0),Size=UDim2.fromOffset(200,18),AnchorPoint=Vector2.new(.5,1),Visible=false,ZIndex=4},overlay)
    end
    local function makeEntry(model)
        local entry={Bones={}}
        entry.Box=create("Frame",{BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=2},overlay)
        entry.Stroke=create("UIStroke",{Thickness=1,Color=config.EnemyColor},entry.Box)
        entry.Name=text()entry.Distance=text()entry.Tags=text()entry.Tracer=line()
        entry.Warning=create("Highlight",{Adornee=model,FillTransparency=1,
            OutlineColor=config.WarningColor,Enabled=false,
            DepthMode=Enum.HighlightDepthMode.AlwaysOnTop},model)
        entry.Health=create("Frame",{BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(16,17,20),Visible=false,ZIndex=2},overlay)
        entry.Fill=create("Frame",{BorderSizePixel=0,AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),BackgroundColor3=config.HealthColor},entry.Health)
        for _,pair in ipairs(links)do
            if model:FindFirstChild(pair[1])and model:FindFirstChild(pair[2])then entry.Bones[#entry.Bones+1]={A=pair[1],B=pair[2],Line=line()}end
        end
        entry.Chams=materialChams.new(model,overlay)
        entries[model]=entry
        return entry
    end
    local function remove(entry)
        for _,key in ipairs({"Box","Name","Distance","Tags","Tracer","Health","Warning"})do entry[key]:Destroy()end
        for _,bone in ipairs(entry.Bones)do bone.Line:Destroy()end
        entry.Chams:Destroy()
    end
    local function project(camera,point)
        local projected,visible=camera:WorldToViewportPoint(point)
        return Vector2.new(projected.X,projected.Y),visible and projected.Z>0
    end
    local function render(camera,origin)
        local seen={}
        local any=config.PlayerESP or config.PlayerNames or config.PlayerDistance or config.PlayerHealth or config.PlayerSkeletons
            or config.PlayerTracers or config.PlayerChams or config.PlayerGlow or config.PlayerShader or config.AttackWarning
        if any then for _,actor in ipairs(state.Actors)do
            local model=actor.Character
            if model.Parent and actor.Root.Parent and(not actor.Friendly or config.ShowTeammates)and(actor.Root.Position-origin).Magnitude<=config.ESPDistance then
                seen[model]=true
                local entry=entries[model]or makeEntry(model)
                entry.Box.Visible=false entry.Name.Visible=false entry.Distance.Visible=false entry.Tags.Visible=false entry.Tracer.Visible=false entry.Health.Visible=false
                entry.Warning.Enabled=config.AttackWarning and actor.Threat
                    and not actor.Friendly and (actor.Root.Position-origin).Magnitude<config.WarningRange
                entry.Warning.OutlineColor=config.WarningColor
                for _,bone in ipairs(entry.Bones)do bone.Line.Visible=false end
                local color=actor.Friendly and config.TeamColor or config.EnemyColor
                local top,topVisible=project(camera,actor.Root.Position+Vector3.new(0,3.5,0))
                local bottom,bottomVisible=project(camera,actor.Root.Position-Vector3.new(0,3.5,0))
                if topVisible and bottomVisible then
                    local height=math.abs(bottom.Y-top.Y)local width=height*.55
                    local x,y=top.X-width/2,math.min(top.Y,bottom.Y)
                    entry.Box.Position=UDim2.fromOffset(x,y)entry.Box.Size=UDim2.fromOffset(width,height)
                    entry.Stroke.Color=color entry.Box.Visible=config.PlayerESP
                    entry.Name.TextSize=config.ESPTextSize entry.Distance.TextSize=config.ESPTextSize entry.Tags.TextSize=config.ESPTextSize
                    entry.Name.Text=actor.Name entry.Name.TextColor3=config.NameColor
                    entry.Name.Position=UDim2.fromOffset(top.X,y-2)entry.Name.Visible=config.PlayerNames
                    entry.Tags.Text=table.concat(actor.Tags or {}," Â· ")
                    entry.Tags.TextColor3=color
                    entry.Tags.Position=UDim2.fromOffset(top.X,y+height+36)
                    entry.Tags.Visible=config.PlayerNames and #entry.Tags.Text>0
                    entry.Distance.Text=string.format("%dm",math.floor((actor.Root.Position-origin).Magnitude/3.57))
                    entry.Distance.TextColor3=config.DistanceColor entry.Distance.Position=UDim2.fromOffset(top.X,y+height+18)entry.Distance.Visible=config.PlayerDistance
                    local humanoid=model:FindFirstChildOfClass("Humanoid")
                    if config.PlayerHealth and humanoid then
                        entry.Health.Position=UDim2.fromOffset(x-5,y)entry.Health.Size=UDim2.fromOffset(3,height)entry.Health.Visible=true
                        entry.Fill.Size=UDim2.fromScale(1,math.clamp(humanoid.Health/math.max(humanoid.MaxHealth,1),0,1))entry.Fill.BackgroundColor3=config.HealthColor
                    end
                    if config.PlayerTracers then drawLine(entry.Tracer,Vector2.new(camera.ViewportSize.X*.5,config.TracerOrigin=="Top"and 3 or config.TracerOrigin=="Center"and camera.ViewportSize.Y*.5 or camera.ViewportSize.Y-3),bottom,config.TracerColor,config.TracerThickness)end
                end
                if config.PlayerSkeletons then for _,bone in ipairs(entry.Bones)do
                    local a,b=model:FindFirstChild(bone.A),model:FindFirstChild(bone.B)
                    if a and b then local pa,va=project(camera,a.Position)local pb,vb=project(camera,b.Position)
                        if va and vb then drawLine(bone.Line,pa,pb,config.SkeletonColor,config.SkeletonThickness)end
                    end
                end end
                if (config.PlayerChams or config.PlayerGlow or config.PlayerShader)and (actor.Root.Position-origin).Magnitude<=config.ChamsDistance and (topVisible or bottomVisible)then
                    entry.Chams:Update(camera,config.ChamsColor,config.ChamsMaterial,config.ChamsTransparency,true,
                        {Base=config.PlayerChams,Glow=config.PlayerGlow,GlowColor=config.GlowColor,GlowIntensity=config.GlowIntensity,Shader=config.PlayerShader,ShaderColor=config.ShaderColor,ShaderIntensity=config.ShaderIntensity})
                else entry.Chams:SetEnabled(false)end
            end
        end end
        for model,entry in pairs(entries)do if not seen[model]then remove(entry)entries[model]=nil end end
    end
    local function cleanup()
        for _,entry in pairs(entries)do remove(entry)end
        table.clear(entries)
    end
    return {Render=render,Cleanup=cleanup}
end

]====],
Chams=[====[


local M = {}
local body = {}
for _, name in ipairs({"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
    "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg",
    "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"}) do body[name] = true end
function M.new(model, parent)
    local self = {Model = model, Saved = {}, Surfaces = {}, Clones = {}}
    local frame = Instance.new("ViewportFrame")
    frame.Name = "MaterialBody" frame.Size = UDim2.fromScale(1, 1)
    frame.BackgroundTransparency = 1 frame.BorderSizePixel = 0 frame.Visible = false
    frame.Ambient = Color3.new(0.8, 0.8, 0.8) frame.LightColor = Color3.new(1, 1, 1)
    frame.LightDirection = Vector3.new(-1, -1, -1)
    
    local gui = Instance.new("ScreenGui") gui.Name = "MaterialBodies"
    gui.IgnoreGuiInset = true gui.ResetOnSpawn = false gui.DisplayOrder = -10
    gui.Parent = parent.Parent frame.Parent = gui
    local world = Instance.new("WorldModel") world.Parent = frame
    local camera = Instance.new("Camera") camera.Parent = frame frame.CurrentCamera = camera
    self.Frame = frame self.Gui = gui
    local glow = Instance.new("Highlight")
    glow.Name = "AxisESPGlow" glow.Adornee = model glow.Enabled = false glow.Parent = model
    function self:SetEnabled(enabled)
        if enabled then return end
        glow.Enabled = false
        self.Mode = nil
        frame.Visible = false
        for obj, props in pairs(self.Saved) do
            if obj.Parent then pcall(function() for key, value in pairs(props) do obj[key] = value end end) end
        end
        table.clear(self.Saved)
        for surface, original in pairs(self.Surfaces) do
            if original.Parent then pcall(function() surface.Parent = original end) end
        end
        table.clear(self.Surfaces)
    end
    function self:Update(sourceCamera, color, materialName, transparency, throughWalls, effects)
        effects = effects or {}
        if not effects.Base and not effects.Shader and effects.Glow then
            self:SetEnabled(false)
            glow.Enabled = true
            glow.DepthMode = throughWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
            glow.FillTransparency = 1
            glow.OutlineColor = effects.GlowColor or color
            glow.OutlineTransparency = 1 - math.clamp(effects.GlowIntensity or 0.7, 0, 1)
            return
        end
        glow.Enabled = effects.Glow == true
        glow.DepthMode = throughWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
        glow.FillTransparency = 1
        glow.OutlineColor = effects.GlowColor or color
        glow.OutlineTransparency = 1 - math.clamp(effects.GlowIntensity or 0.7, 0, 1)
        if effects.Shader then color = effects.ShaderColor or color materialName = "ForceField" transparency = 1 - (1 - transparency) * math.clamp(effects.ShaderIntensity or 0.5,0,1) end
        if self.Mode ~= nil and self.Mode ~= throughWalls then self:SetEnabled(false) end
        self.Mode = throughWalls
        local material = Enum.Material[materialName] or Enum.Material.Neon
        camera.CFrame = sourceCamera.CFrame camera.FieldOfView = sourceCamera.FieldOfView
        camera.FieldOfViewMode = sourceCamera.FieldOfViewMode
        frame.Visible = throughWalls
        if not throughWalls then
            for _, clothing in ipairs(model:GetChildren()) do
                if clothing:IsA("Shirt") or clothing:IsA("Pants") or clothing:IsA("ShirtGraphic") then
                    self.Surfaces[clothing] = model clothing.Parent = nil
                end
            end
        end
        for _, part in ipairs(model:GetChildren()) do
            if part:IsA("BasePart") and body[part.Name] and part.Transparency < 1 then
                if throughWalls then
                    local copy = self.Clones[part]
                    if not copy then
                        local previous = part.Archivable part.Archivable = true
                        copy = part:Clone() part.Archivable = previous
                        if copy then
                            for _, obj in ipairs(copy:GetDescendants()) do
                                if obj:IsA("SpecialMesh") then obj.TextureId = "" obj.VertexColor = Vector3.new(1, 1, 1)
                                elseif not obj:IsA("DataModelMesh") and not obj:IsA("Bone") then obj:Destroy() end
                            end
                            copy.Anchored = true copy.CanCollide = false copy.CanTouch = false copy.CanQuery = false
                            if copy:IsA("MeshPart") then copy.TextureID = "" end
                            copy.Parent = world self.Clones[part] = copy
                        end
                    end
                    if copy then
                        copy.CFrame = part.CFrame copy.Size = part.Size copy.Color = color
                        copy.Reflectance = effects.Shader and math.clamp(effects.ShaderIntensity or 0.5, 0, 1) or 0
                        copy.Material = material copy.Transparency = transparency copy.LocalTransparencyModifier = 0
                    end
                else
                    if not self.Saved[part] then
                        local props = {Color = part.Color, Material = part.Material, Transparency = part.Transparency}
                        if part:IsA("MeshPart") then props.TextureID = part.TextureID end
                        self.Saved[part] = props
                    end
                    part.Color = color part.Material = material part.Transparency = transparency
                    if part:IsA("MeshPart") then part.TextureID = "" end
                    for _, obj in ipairs(part:GetDescendants()) do
                        if obj:IsA("SurfaceAppearance") then self.Surfaces[obj] = obj.Parent obj.Parent = nil
                        elseif obj:IsA("SpecialMesh") then
                            if not self.Saved[obj] then self.Saved[obj] = {TextureId = obj.TextureId, VertexColor = obj.VertexColor} end
                            obj.TextureId = "" obj.VertexColor = Vector3.new(1, 1, 1)
                        elseif obj:IsA("Decal") or obj:IsA("Texture") then
                            if not self.Saved[obj] then self.Saved[obj] = {Transparency = obj.Transparency} end
                            obj.Transparency = 1
                        end
                    end
                end
            end
        end
        for part, copy in pairs(self.Clones) do
            if part.Parent ~= model then copy:Destroy() self.Clones[part] = nil end
        end
    end
    function self:Destroy() self:SetEnabled(false) glow:Destroy() gui:Destroy() end
    return self
end
return M

]====],
Appearance=[====[

return function(context)
    local players=game:GetService("Players")
    local player=players.LocalPlayer
    local config,state=context.Config,context.State
    local controller={}
    local generation=0
    local active
    local hidden={}
    for _,object in ipairs(workspace.CurrentCamera:GetChildren())do
        if object.Name=="AxisAppearance"then object:Destroy()end
    end
    local presets={
        ["Baby Sponge"]={Outfit=5224580077942468},
        ["Triple T"]={Outfit=5604556804819813},
        ["Mega Skipper"]={Outfit=5175938875457362},
        ["Mini Cristiano Ronaldo"]={Outfit=4832136926212054},
        ["Hulk"]={Outfit=6415971721519034},
        ["Terence Bird"]={Outfit=6190707410270776},
        ["Snow Leopard Mei Mei"]={Outfit=5709323907894613},
        ["Little Kitten"]={Outfit=5022136247843657},
        ["Chunky Triple T"]={Asset=74292470503949,Type=Enum.AccessoryType.Back},
        ["Mama Coco Suit"]={Asset=125521988456587,Type=Enum.AccessoryType.Shirt,Layered=true},
    }
    local anchors={Head="NeckRigAttachment",UpperTorso="WaistRigAttachment",LowerTorso="RootRigAttachment",
        LeftUpperArm="LeftShoulderRigAttachment",RightUpperArm="RightShoulderRigAttachment",
        LeftLowerArm="LeftElbowRigAttachment",RightLowerArm="RightElbowRigAttachment",
        LeftHand="LeftWristRigAttachment",RightHand="RightWristRigAttachment",
        LeftUpperLeg="LeftHipRigAttachment",RightUpperLeg="RightHipRigAttachment",
        LeftLowerLeg="LeftKneeRigAttachment",RightLowerLeg="RightKneeRigAttachment",
        LeftFoot="LeftAnkleRigAttachment",RightFoot="RightAnkleRigAttachment"}
    local function clear()
        if active then active.Model:Destroy()active=nil end
        for part,value in pairs(hidden)do
            if part.Parent then part.LocalTransparencyModifier=value end
        end
        table.clear(hidden)
    end
    local function hide(parts)
        for _,part in ipairs(parts)do
            if part:IsA("BasePart")and(anchors[part.Name]or part:FindFirstAncestorOfClass("Accessory"))then
                if hidden[part]==nil then hidden[part]=part.LocalTransparencyModifier end
                part.LocalTransparencyModifier=1
            end
        end
    end
    function controller.Refresh()
        generation+=1
        local request=generation
        clear()
        if not config.CustomModel or not state.Alive then return end
        local character=player.Character
        local preset=presets[config.ModelPreset]
        if not character or not preset then return end
        task.spawn(function()
            local model,description
            local ok,err=pcall(function()
                local humanoid=character:FindFirstChildOfClass("Humanoid")
                assert(humanoid and humanoid.RigType==Enum.HumanoidRigType.R15,"Appearance requires an R15 character")
                if preset.Outfit then
                    description=players:GetHumanoidDescriptionFromOutfitIdAsync(preset.Outfit)
                else
                    description=humanoid:GetAppliedDescription()
                    description:SetAccessories({},true)
                    description:SetAccessories({{AssetId=preset.Asset,AccessoryType=preset.Type,IsLayered=preset.Layered==true,Order=1}},true)
                end
                model=players:CreateHumanoidModelFromDescriptionAsync(description,Enum.HumanoidRigType.R15)
                description:Destroy()description=nil
                if request~=generation or not state.Alive or player.Character~=character then return end
                model.Name="AxisAppearance"
                local generatedHumanoid=model:FindFirstChildOfClass("Humanoid")
                if generatedHumanoid then generatedHumanoid:Destroy()end
                for _,obj in ipairs(model:GetDescendants())do
                    if obj:IsA("BasePart")then
                        obj.Anchored=true obj.CanCollide=false obj.CanTouch=false obj.CanQuery=false obj.Massless=true
                    elseif obj:IsA("LuaSourceContainer")or obj:IsA("BodyMover")or obj:IsA("Constraint")then obj:Destroy()end
                end
                local sourceHead=model:FindFirstChild("Head")
                local liveHead=character:FindFirstChild("Head")
                local sourceFoot=model:FindFirstChild("LeftFoot")
                local liveFoot=character:FindFirstChild("LeftFoot")
                if sourceHead and liveHead and sourceFoot and liveFoot then
                    local height=math.abs(sourceHead.Position.Y-sourceFoot.Position.Y)+sourceHead.Size.Y/2+sourceFoot.Size.Y/2
                    local target=math.abs(liveHead.Position.Y-liveFoot.Position.Y)+liveHead.Size.Y/2+liveFoot.Size.Y/2
                    if height>.1 then model:ScaleTo(math.clamp(target/height,.1,10))end
                end
                local mappings={}
                local body={}
                local parents={UpperTorso="LowerTorso",Head="UpperTorso",
                    LeftUpperArm="UpperTorso",RightUpperArm="UpperTorso",
                    LeftLowerArm="LeftUpperArm",RightLowerArm="RightUpperArm",
                    LeftHand="LeftLowerArm",RightHand="RightLowerArm",
                    LeftUpperLeg="LowerTorso",RightUpperLeg="LowerTorso",
                    LeftLowerLeg="LeftUpperLeg",RightLowerLeg="RightUpperLeg",
                    LeftFoot="LeftLowerLeg",RightFoot="RightLowerLeg"}
                local order={"LowerTorso","UpperTorso","Head","LeftUpperArm","LeftLowerArm","LeftHand",
                    "RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot",
                    "RightUpperLeg","RightLowerLeg","RightFoot"}
                for _,name in ipairs(order)do
                    local part=model:FindFirstChild(name)
                    local target=character:FindFirstChild(name)
                    assert(part and target,"Missing avatar limb: "..name)
                    local parentName=parents[name]
                    local entry={Part=part,Target=target}
                    if parentName then
                        local parent=model:FindFirstChild(parentName)
                        local liveParent=character:FindFirstChild(parentName)
                        local jointName=anchors[name]
                        local a0=parent:FindFirstChild(jointName)
                        local a1=part:FindFirstChild(jointName)
                        local b0=liveParent:FindFirstChild(jointName)
                        local b1=target:FindFirstChild(jointName)
                        assert(a0 and a1 and b0 and b1,"Missing rig attachment: "..jointName)
                        entry.Parent=parent entry.LiveParent=liveParent
                        entry.C0=a0.CFrame entry.C1=a1.CFrame
                        entry.LiveC0=b0.CFrame entry.LiveC1=b1.CFrame
                        for _,joint in ipairs(part:GetChildren())do
                            if joint:IsA("Motor6D")and joint.Part0==parent then entry.Motor=joint break end
                        end
                        if not entry.Motor then
                            for _,joint in ipairs(parent:GetChildren())do
                                if joint:IsA("Motor6D")and joint.Part1==part then entry.Motor=joint break end
                            end
                        end
                        if not entry.Motor then
                            local joint=Instance.new("Motor6D")
                            joint.Name=jointName:gsub("RigAttachment","")
                            joint.Part0=parent joint.Part1=part joint.C0=entry.C0 joint.C1=entry.C1
                            joint.Parent=part entry.Motor=joint
                        end
                    end
                    table.insert(mappings,entry)
                    body[part]=true
                end
                for _,accessory in ipairs(model:GetChildren())do
                    if accessory:IsA("Accessory")then
                        local handle=accessory:FindFirstChild("Handle")
                        local attachment=handle and handle:FindFirstChildWhichIsA("Attachment")
                        local match
                        if attachment then
                            for part in pairs(body)do
                                local found=part:FindFirstChild(attachment.Name)
                                if found then match=found break end
                            end
                        end
                        if handle and match then
                            table.insert(mappings,{Part=handle,Source=match.Parent,Offset=match.CFrame*attachment.CFrame:Inverse()})
                        elseif handle then error("Accessory attachment unavailable")end
                    end
                end
                for _,obj in ipairs(model:GetDescendants())do
                    if obj:IsA("JointInstance")then
                        if not obj.Part0 or not obj.Part1 or obj.Part0.Name=="HumanoidRootPart"
                            or not obj.Part0:IsDescendantOf(model)or not obj.Part1:IsDescendantOf(model)then obj:Destroy()end
                    end
                end
                local root=model:FindFirstChild("HumanoidRootPart")
                model.PrimaryPart=nil
                if root then root:Destroy()end
                for _,entry in ipairs(mappings)do
                    if entry.Parent then
                        local pose=(entry.LiveParent.CFrame*entry.LiveC0):ToObjectSpace(entry.Target.CFrame*entry.LiveC1).Rotation
                        entry.Part.CFrame=entry.Parent.CFrame*entry.C0*pose*entry.C1:Inverse()
                        if entry.Motor then entry.Motor.Transform=pose end
                    elseif entry.Target then entry.Part.CFrame=entry.Target.CFrame
                    else entry.Part.CFrame=entry.Source.CFrame*entry.Offset end
                end
                if request~=generation or not state.Alive or player.Character~=character then return end
                local liveParts=character:GetDescendants()
                active={Model=model,Character=character,Mappings=mappings,LiveParts=liveParts}
                model.Parent=workspace.CurrentCamera
                model=nil
                state.Errors.appearance=nil
            end)
            if description then description:Destroy()end
            if model then model:Destroy()end
            if not ok and request==generation then state.Errors.appearance=tostring(err)clear()end
        end)
    end
    function controller.Step()
        if not active then return end
        if player.Character~=active.Character or not config.CustomModel then controller.Refresh()return end
        local camera=workspace.CurrentCamera
        if not camera then return end
        if active.Model.Parent~=camera then active.Model.Parent=camera end
        local head=active.Character:FindFirstChild("Head")
        local invisible=head and(camera.CFrame.Position-head.Position).Magnitude<1
        for _,entry in ipairs(active.Mappings)do
            if entry.Parent then
                local pose=(entry.LiveParent.CFrame*entry.LiveC0):ToObjectSpace(entry.Target.CFrame*entry.LiveC1).Rotation
                entry.Part.CFrame=entry.Parent.CFrame*entry.C0*pose*entry.C1:Inverse()
                if entry.Motor then entry.Motor.Transform=pose end
            elseif entry.Target then entry.Part.CFrame=entry.Target.CFrame
            else entry.Part.CFrame=entry.Source.CFrame*entry.Offset end
            entry.Part.LocalTransparencyModifier=invisible and 1 or 0
        end
        hide(active.LiveParts)
    end
    function controller.Cleanup()generation+=1 clear()end
    context.Connect(player.CharacterAdded,function(character)
        task.spawn(function()
            character:WaitForChild("Humanoid",10)
            character:WaitForChild("LeftFoot",10)
            if state.Alive and player.Character==character then controller.Refresh()end
        end)
    end)
    context.Connect(player.CharacterRemoving,function()controller.Cleanup()end)
    controller.Refresh()
    return controller
end

]====],
Teleport=[====[
return function(context)
    local state=context.State
    local environment=context.Environment
    local queue=environment.queue_on_teleport or environment.queueonteleport or queue_on_teleport or queueonteleport
    if type(queue)~="function"then
        for _,name in ipairs({"syn","fluxus"})do
            local executor=environment[name]
            if type(executor)=="table"and type(executor.queue_on_teleport)=="function"then queue=executor.queue_on_teleport break end
        end
    end
    if type(queue)~="function"then state.TeleportAutoload="Unsupported"return false end
    local source
    local function bootstrap()
        if source then return source end
        local entries={}
        for name,value in pairs(context.Sources)do
            assert(type(name)=="string"and type(value)=="string","Invalid teleport module")
            table.insert(entries,"["..string.format("%q",name).."]="..string.format("%q",value))
        end
        table.sort(entries)
        source="if not game:IsLoaded()then game.Loaded:Wait()end\n"
            .."if game.GameId~="..tostring(context.GameId).." then return end\n"
            .."local e=getgenv and getgenv()or _G\n"
            .."local job=tostring(game.PlaceId)..':'..tostring(game.JobId)\n"
            .."if e.AxisRobRushTeleportJob==job then return end\n"
            .."e.AxisRobRushTeleportJob=job\n"
            .."local Sources={"..table.concat(entries,",").."}\n"
            .."local ok,err=pcall(function()return assert(loadstring(Sources.Core,'AxisRobRush'))(Sources)end)\n"
            .."if not ok then e.AxisRobRushTeleportJob=nil error(err,0)end"
        return source
    end
    local queued=false
    local function enqueue(status)
        if not state.Alive or queued then return end
        if status~=Enum.TeleportState.Started and status~=Enum.TeleportState.InProgress then return end
        if context.Flush then pcall(context.Flush)end
        local ok,err=pcall(function()queue(bootstrap())end)
        if ok then queued=true state.TeleportAutoload="Queued"
        else state.TeleportAutoload="Failed"state.Errors.teleport=tostring(err)end
    end
    context.Connect(context.Player.OnTeleport,enqueue)
    context.Connect(context.TeleportService.TeleportInitFailed,function(player)
        if player==context.Player then queued=false state.TeleportAutoload="Ready"end
    end)
    state.TeleportAutoload="Ready"
    return true
end

]====],
Core=[====[
local Sources=...
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Http=game:GetService("HttpService")
local Lighting=game:GetService("Lighting")
local Player=Players.LocalPlayer
local Env=getgenv and getgenv()or _G
if type(Env.AxisRobRushUnload)=="function"then Env.AxisRobRushUnload()end
local C={SilentAim=false,AutoShoot=false,SilentFOV=true,SilentPart="Head",HitChance=100,SilentDistance=650,
 SilentTeam=true,SilentWall=true,SilentAlive=true,SilentDowned=true,Aimbot=false,AimFOV=true,AimTeam=true,AimWall=true,AimAlive=true,AimDowned=true,
 AimPart="Head",AimDistance=650,AimStrength=5,AimSpeed=2,AimSmoothing=.35,AimAlways=false,Radius=160,Prediction=0,
 Triggerbot=false,TriggerFOV=true,TriggerPart="Head",TriggerReaction=.05,TriggerTeam=true,TriggerWall=true,TriggerAlive=true,TriggerDowned=true,
 KillAura=false,AuraRange=150,AuraPart="Head",AuraTeam=true,AuraWall=true,AuraAlive=true,AuraDowned=true,
 MeleeAura=false,MeleeRange=6,FaceTarget=true,MeleeTeam=true,MeleeAlive=true,NoRecoil=false,NoSpread=false,NoSway=false,InstantEquip=false,
 FireRate=false,FireMultiplier=1.5,PunchSpeed=false,PunchMultiplier=1.5,HitboxExpander=false,HitboxPart="Head",HitboxSize=5,HitboxTransparency=.7,HitboxTeam=true,
 FastCrawl=false,CrawlSpeed=12,AutoRespawn=false,SpeedBoost=false,WalkSpeed=20,Fly=false,FlySpeed=45,Noclip=false,InfiniteJump=false,
 VehicleFly=false,VehicleFlySpeed=90,VehicleSpeed=false,VehicleMultiplier=2,VehicleCap=120,AutoFlip=false,
 AutoFarm=false,RobStores=false,SellSlots=24,FarmSprint=true,FarmSpeed=20,FarmStuck=false,FarmRange=1500,
 AntiAim=false,AAYaw="Backward",AASpeed=120,AAJitter=60,Desync=false,DesyncAngle=90,
 CustomModel=false,ModelPreset="Baby Sponge",PlayerESP=false,PlayerNames=false,PlayerHealth=false,PlayerDistance=false,PlayerSkeletons=false,
 PlayerTracers=false,ShowTeammates=false,AttackWarning=false,WarningRange=100,ESPDistance=1200,ESPTextSize=12,SkeletonThickness=1,TracerOrigin="Bottom",TracerThickness=1,
 PlayerChams=false,ChamsMaterial="Neon",ChamsTransparency=.5,ChamsDistance=500,PlayerGlow=false,GlowIntensity=.5,PlayerShader=false,ShaderIntensity=.5,
 FOVCircle=false,AimMarker=false,BulletTracers=false,TracerLifetime=.5,TracerWidth=.05,Crosshair=false,CrosshairSize=5,
 LootESP=false,LootDistance=250,VehicleESP=false,CustomLighting=false,Brightness=2,ClockTime=14,RemoveFog=false,CustomFOV=false,FieldOfView=80}
local blue=Color3.fromRGB(51,145,255)
for _,key in ipairs({"EnemyColor","NameColor","DistanceColor","SkeletonColor","TracerColor","ChamsColor","GlowColor","ShaderColor","FOVColor","MarkerColor","BulletColor","LootColor"})do C[key]=blue end
C.TeamColor=Color3.fromRGB(90,220,150)C.HealthColor=C.TeamColor C.WarningColor=Color3.fromRGB(255,80,80)
local S={Alive=true,Errors={},Actors={},Connections={},Patches={},Hitboxes={},Prompts={},Vehicles={},PromptCooldown={},Native={},LastAction=0}
local function connect(signal,fn)local c=signal:Connect(fn)table.insert(S.Connections,c)return c end
local function create(class,properties,parent)local x=Instance.new(class)for k,v in pairs(properties)do x[k]=v end x.Parent=parent return x end
local function native(fn,...)
 local getter=getthreadidentity or getidentity local setter=setthreadidentity or setidentity
 local identity=getter and getter()or 8 if setter then setter(2)end
 local result=table.pack(pcall(fn,...))if setter then setter(identity)end
 if not result[1]then error(result[2],0)end return table.unpack(result,2,result.n)
end
local function character()local ch=Player.Character return ch,ch and ch:FindFirstChildOfClass("Humanoid"),ch and ch:FindFirstChild("HumanoidRootPart")end
local function record(key,err)S.Errors[key]=tostring(err)end
local function guarded(key,fn,... )local ok,err=pcall(fn,...)if not ok then record(key,err)end end
local Weapons=RS:WaitForChild("RobRushWeapons",15)
assert(Weapons,"Rob Rush weapons unavailable")
local CharacterFolder=RS:WaitForChild("RobRushCharacter",15)
local GF=native(require,Weapons:WaitForChild("GunFeel"))
local WC=native(require,Weapons:WaitForChild("Config"))
local Loot=native(require,CharacterFolder:WaitForChild("Loot"))
local Inventory=CharacterFolder:WaitForChild("Inventory")
local CharacterEvent=CharacterFolder:FindFirstChild("CharacterEvent")
local function patch(t,k,value)
 local map=S.Patches[t]if not map then map={}S.Patches[t]=map end
 if not map[k]then map[k]={Old=t[k],New=value}else map[k].New=value end t[k]=value
end
local function restorePatches()
 for t,map in pairs(S.Patches)do for k,v in pairs(map)do if t[k]==v.New then t[k]=v.Old end end end table.clear(S.Patches)
end
local function sameTeam(p)
 if p.Team~=nil and Player.Team~=nil then return p.Team==Player.Team end
 local a,b=Player:GetAttribute("RRRole"),p:GetAttribute("RRRole")
 return a=="Police"and b=="Police"or false
end
local function actorRefresh()
 local _,_,localRoot=character()
 local actors={}for _,p in ipairs(Players:GetPlayers())do if p~=Player then
  local ch=p.Character local root=ch and ch:FindFirstChild("HumanoidRootPart")
  if root then
   local weapon=ch:GetAttribute("Weapon")local delta=localRoot and localRoot.Position-root.Position
   local threat=weapon and weapon~="Fists"and delta and delta.Magnitude>.01 and root.CFrame.LookVector:Dot(delta.Unit)>.85 and ch:GetAttribute("RRState")==nil
   table.insert(actors,{Player=p,Character=ch,Root=root,Friendly=sameTeam(p),Name=p.DisplayName,Tags={p:GetAttribute("RRRole")or "Civilian"},Threat=threat==true})
  end
 end end S.Actors=actors
end
local function target(prefix,partKey,distance,useFov)
 local camera=workspace.CurrentCamera local ch,hum,root=character()if not camera or not root or not hum or hum.Health<=0 then return end
 local best,score=nil,math.huge local center=camera.ViewportSize*.5
 for _,a in ipairs(S.Actors)do if a.Character.Parent and a.Root.Parent then
  local h=a.Character:FindFirstChildOfClass("Humanoid")local part=a.Character:FindFirstChild(partKey)or a.Root
  local valid=(not C[prefix.."Team"]or not a.Friendly)and(not C[prefix.."Alive"]or h and h.Health>0)
   and(not C[prefix.."Downed"]or a.Character:GetAttribute("RRState")==nil)
  local range=(part.Position-root.Position).Magnitude
  if valid and range<=distance then
   local point,on=camera:WorldToViewportPoint(part.Position)local pixels=(Vector2.new(point.X,point.Y)-center).Magnitude
   if not useFov or on and pixels<=C.Radius then
    if C[prefix.."Wall"]then local rp=RaycastParams.new()rp.FilterType=Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances={ch,camera}
     local hit=workspace:Raycast(camera.CFrame.Position,part.Position-camera.CFrame.Position,rp)
     valid=not hit or hit.Instance:IsDescendantOf(a.Character)
    end
    local value=useFov and pixels or range
    if valid and value<score then best={Actor=a,Part=part,Position=part.Position+part.AssemblyLinearVelocity*C.Prediction}score=value end
   end
  end
 end end return best
end
local function allowed()
 local ch,h,root=character()
 return ch and root and h and h.Health>0 and not h.SeatPart and not ch:GetAttribute("RRState")and not Player:GetAttribute("RRMenuOpen")
  and not Player:GetAttribute("RRCityMapOpen")and not Input:GetFocusedTextBox()and not(S.Window and S.Window.IsOpen)
end
local function discover()
 if not getgc then return end
 local scriptObject=Player.PlayerScripts:FindFirstChild("CombatClient")
 if not scriptObject then return end
 for _,fn in ipairs(getgc())do if type(fn)=="function"then
  local ok,env=pcall(getfenv,fn)
  if ok and env and env.script==scriptObject then
   local yes,name=pcall(debug.info,fn,"n")
   if yes and(name=="fire"or name=="punch"or name=="reload"or name=="equip")then S.Native[name]=fn end
  end
 end end
end
local function action(name,...)
 if not allowed()then return false end
 if Player:GetAttribute("RRRole")=="Civilian"then return false end
 if name=="fire"and not GF.data()then return false end
 if name=="punch"and GF.data()then return false end
 local fn=S.Native[name]if fn then local ok,err=pcall(native,fn,...)if not ok then record(name,err)end return ok end
 if name=="fire"or name=="punch"then
  if mouse1click then mouse1click()return true end
 end
 if os.clock()-(S.ActionNotice or -100)>10 then
  S.ActionNotice=os.clock()
  if S.Library then S.Library:Notification({Title="Axis",Description="Native action unavailable on this executor",Duration=4})end
 end
 return false
end
local overlay=create("ScreenGui",{Name="AxisRobRushVisuals",IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=90},Player.PlayerGui)
local fov=create("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Visible=false},overlay)
create("UICorner",{CornerRadius=UDim.new(1,0)},fov)local fovStroke=create("UIStroke",{Color=blue,Thickness=1},fov)
local marker=create("Frame",{Size=UDim2.fromOffset(8,8),AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,Visible=false},overlay)
local markerStroke=create("UIStroke",{Color=blue,Thickness=1},marker)
local crosshair=create("TextLabel",{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(30,30),Text="+",Font=Enum.Font.Gotham,TextSize=20,TextColor3=blue,Visible=false},overlay)
local PV=assert(loadstring(Sources.PlayerVisuals))()({Config=C,State=S,Overlay=overlay,Create=create,Chams=Sources.Chams})
local Appearance=assert(loadstring(Sources.Appearance))()({Config=C,State=S,Connect=connect})
local originalShot=GF.computeShot
local function tracer(a,b)
 if not C.BulletTracers then return end
 local part=create("Part",{Name="AxisShot",Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Transparency=1,Size=Vector3.one,CFrame=CFrame.new(a)},workspace.CurrentCamera)
 local first=create("Attachment",{},part)local last=create("Attachment",{Position=b-a},part)
 create("Beam",{Attachment0=first,Attachment1=last,Color=ColorSequence.new(C.BulletColor),Width0=C.TracerWidth,Width1=C.TracerWidth,FaceCamera=true,LightEmission=1},part)
 game:GetService("Debris"):AddItem(part,C.TracerLifetime)
end
local shotWrapper=function(w,feet,crouch,cf,aimed,ignore)
 local chosen=S.ForcedTarget
 if not chosen and C.SilentAim and allowed()and math.random()*100<=C.HitChance then chosen=target("Silent",C.SilentPart,C.SilentDistance,C.SilentFOV)end
 if chosen and chosen.Part.Parent then cf=CFrame.lookAt(cf.Position,chosen.Position)end
 local result=originalShot(w,feet,crouch,cf,aimed,ignore)
 if C.NoSpread then result.dir=cf.LookVector for i in ipairs(result.pellets)do result.pellets[i]=result.dir end result.spreadX=0 result.spreadY=0 end
 tracer(result.origin,result.origin+result.dir*math.min(result.range,300))
 return result
end
patch(GF,"computeShot",shotWrapper)
local originalRecoil=GF.recoilStep patch(GF,"recoilStep",function(...)local v=originalRecoil(...)return C.NoRecoil and Vector2.zero or v end)
local originalPoint=GF.pointStep patch(GF,"pointStep",function(...)local a,b=originalPoint(...)if C.NoSway then return 0,0 end return a,b end)
local originalKick=GF.kickStep patch(GF,"kickStep",function(...)local a,b=originalKick(...)if C.NoRecoil then return 0,0 end return a,b end)
local function weaponSettings()
 for _,w in pairs(WC)do if type(w)=="table"then
  if w.rr then
   local function change(t,k,enabled,value)
    local m=S.Patches[t]local old=m and m[k]and m[k].Old or t[k]
    if old~=nil then patch(t,k,enabled and value(old)or old)end
   end
   change(w.rr,"cd",C.FireRate,function(v)return v/C.FireMultiplier end)
   change(w,"take",C.InstantEquip,function()return 0 end)
  end
 end end
 for _,p in ipairs(WC.Fists.punches)do
  for _,k in ipairs({"cooldown","hitAt"})do local m=S.Patches[p]local old=m and m[k]and m[k].Old or p[k]patch(p,k,C.PunchSpeed and old/C.PunchMultiplier or old)end
 end
 for _,name in ipairs({"stand","crouch","aimStand","aimCrouch","sprint"})do
  local values=GF.CAM[name]
  if values then for i=3,5 do local map=S.Patches[values]local old=map and map[i]and map[i].Old or values[i]if old then patch(values,i,C.NoSway and 0 or old)end end end
 end
end
local function restoreHitboxes()
 for part,v in pairs(S.Hitboxes)do if part.Parent then part.Size=v.Size part.Transparency=v.Transparency part.CanCollide=v.CanCollide end end table.clear(S.Hitboxes)
end
local function hitboxes()
 local seen={}
 if C.HitboxExpander then for _,a in ipairs(S.Actors)do if not C.HitboxTeam or not a.Friendly then
  local part=a.Character:FindFirstChild(C.HitboxPart)if part and part:IsA("BasePart")then
   if not S.Hitboxes[part]then S.Hitboxes[part]={Size=part.Size,Transparency=part.Transparency,CanCollide=part.CanCollide}end
   seen[part]=true part.Size=Vector3.one*C.HitboxSize part.Transparency=C.HitboxTransparency part.CanCollide=false
  end
 end end end
 for part,v in pairs(S.Hitboxes)do if not seen[part]then if part.Parent then part.Size=v.Size part.Transparency=v.Transparency part.CanCollide=v.CanCollide end S.Hitboxes[part]=nil end end
end
local triggerTarget,triggerAt
local function combatStep(dt)
 if not allowed()then triggerTarget=nil return end
 local camera=workspace.CurrentCamera
 if C.Aimbot and(C.AimAlways or Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2))then
  local t=target("Aim",C.AimPart,C.AimDistance,C.AimFOV)
  if t then local alpha=1-math.exp(-dt*C.AimStrength*C.AimSpeed/math.max(C.AimSmoothing,.02))camera.CFrame=camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position,t.Position),alpha)end
 end
 local selected
 if C.KillAura then selected=target("Aura",C.AuraPart,C.AuraRange,false)
 elseif C.SilentAim and C.AutoShoot then selected=target("Silent",C.SilentPart,C.SilentDistance,C.SilentFOV)end
 local now=os.clock()
 if C.Triggerbot and not selected then
  local t=target("Trigger",C.TriggerPart,C.SilentDistance,C.TriggerFOV)
  if t then
   local rp=RaycastParams.new()rp.FilterType=Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances={Player.Character,camera}
   local hit=workspace:Raycast(camera.CFrame.Position,camera.CFrame.LookVector*C.SilentDistance,rp)
   if not hit or not hit.Instance:IsDescendantOf(t.Actor.Character)then t=nil end
  end
  if t and triggerTarget==t.Part then if now-triggerAt>=C.TriggerReaction then selected=t end
  elseif t then triggerTarget=t.Part triggerAt=now else triggerTarget=nil end
 else triggerTarget=nil end
 if selected and now-S.LastAction>.045 then
  S.ForcedTarget=selected action("fire",true)S.ForcedTarget=nil S.LastAction=now
 elseif C.MeleeAura and now-S.LastAction>.12 then
  local t=target("Melee","HumanoidRootPart",C.MeleeRange,false)
  if t then local _,_,root=character()if C.FaceTarget then local d=t.Position-root.Position if d.Magnitude>.01 then root.CFrame=CFrame.lookAt(root.Position,root.Position+Vector3.new(d.X,0,d.Z))end end action("punch")S.LastAction=now end
 end
end
local savedHumanoid,savedWalk,savedRotate,savedRoot,desyncFrame,desyncAngular
local collision={}
local function restoreMovement()
 if savedHumanoid and savedHumanoid.Parent then savedHumanoid.WalkSpeed=savedWalk savedHumanoid.AutoRotate=savedRotate end
 savedHumanoid=nil
 for p,v in pairs(collision)do if p.Parent then p.CanCollide=v end end table.clear(collision)
end
local function movement(dt)
 local ch,h,root=character()if not h or not root then restoreMovement()return end
 if savedHumanoid~=h then restoreMovement()savedHumanoid=h savedWalk=h.WalkSpeed savedRotate=h.AutoRotate end
 local free=h.Health>0 and not h.SeatPart and not ch:GetAttribute("RRState")
 local speed=C.SpeedBoost and C.WalkSpeed or C.AutoFarm and C.FarmSprint and C.FarmSpeed or C.FastCrawl and ch:GetAttribute("RRState")=="Knocked"and C.CrawlSpeed
 if speed then h.WalkSpeed=speed elseif S.SpeedApplied then h.WalkSpeed=savedWalk end S.SpeedApplied=speed~=false and speed~=nil
 if free and(C.Noclip or C.AutoFarm and C.FarmStuck and os.clock()<(S.StuckUntil or 0))then for _,p in ipairs(ch:GetDescendants())do if p:IsA("BasePart")then if collision[p]==nil then collision[p]=p.CanCollide end p.CanCollide=false end end
 elseif next(collision)then for p,v in pairs(collision)do if p.Parent then p.CanCollide=v end end table.clear(collision)end
 local camera=workspace.CurrentCamera
 if C.Fly and free and not Input:GetFocusedTextBox()then
  local d=h.MoveDirection
  local y=(Input:IsKeyDown(Enum.KeyCode.Space)and 1 or 0)-(Input:IsKeyDown(Enum.KeyCode.LeftControl)and 1 or 0)
  root.AssemblyLinearVelocity=(d+Vector3.new(0,y,0))*C.FlySpeed
 end
 if C.AntiAim and free and not(S.Window and S.Window.IsOpen)then
  h.AutoRotate=false local t=os.clock()local angle=C.AAYaw=="Spin"and t*math.rad(C.AASpeed)or C.AAYaw=="Jitter"and math.rad(C.AAJitter)*(math.floor(t*8)%2==0 and 1 or -1)or math.pi
  local _,yaw=camera.CFrame:ToOrientation()root.CFrame=CFrame.new(root.Position)*CFrame.Angles(0,yaw+angle,0)
 elseif h.AutoRotate~=savedRotate then h.AutoRotate=savedRotate end
 if C.Desync and free and allowed()then savedRoot=root desyncFrame=root.CFrame desyncAngular=root.AssemblyAngularVelocity root.CFrame=root.CFrame*CFrame.Angles(0,math.rad(C.DesyncAngle)*(math.floor(os.clock()*10)%2==0 and 1 or -1),0)end
end
local function restoreDesync()
 if savedRoot and savedRoot.Parent and desyncFrame then
  savedRoot.CFrame=CFrame.new(savedRoot.Position)*desyncFrame.Rotation savedRoot.AssemblyAngularVelocity=desyncAngular
 end savedRoot=nil desyncFrame=nil
end
local function flip()
 local _,h=character()local seat=h and h.SeatPart local car=seat and seat.Parent
 if car and car:GetAttribute("CarKey")then local cars=RS:FindFirstChild("RobRushCars")local remote=cars and cars:FindFirstChild("CarAction")
  if remote then remote:FireServer("flip",car)end
 end
end
local function vehicleStep(dt)
 local _,h=character()local seat=h and h.SeatPart local car=seat and seat.Parent
 if not car or not car:GetAttribute("CarKey")or not seat:IsA("VehicleSeat")then return end
 local body=car:FindFirstChild("Chassis")if not body or not body:IsA("BasePart")then return end
 if C.VehicleFly then
  local camera=workspace.CurrentCamera local up=(Input:IsKeyDown(Enum.KeyCode.Space)and 1 or 0)-(Input:IsKeyDown(Enum.KeyCode.LeftControl)and 1 or 0)
  local d=camera.CFrame.LookVector*seat.ThrottleFloat+camera.CFrame.RightVector*seat.SteerFloat+Vector3.new(0,up,0)
  body.AssemblyLinearVelocity=d.Magnitude>1 and d.Unit*C.VehicleFlySpeed or d*C.VehicleFlySpeed body.AssemblyAngularVelocity=Vector3.zero
 elseif C.VehicleSpeed and seat.ThrottleFloat~=0 then
  local velocity=body.AssemblyLinearVelocity local flat=Vector3.new(velocity.X,0,velocity.Z)
  local nextSpeed=math.min(C.VehicleCap,flat.Magnitude+math.max(flat.Magnitude,10)*(C.VehicleMultiplier-1)*dt)
  local d=flat.Magnitude>2 and flat.Unit or body.CFrame.LookVector*seat.ThrottleFloat
  body.AssemblyLinearVelocity=Vector3.new(d.X*nextSpeed,velocity.Y,d.Z*nextSpeed)
 end
 if C.AutoFlip and body.CFrame.UpVector.Y<.2 and os.clock()-(S.LastFlip or 0)>3 then S.LastFlip=os.clock()flip()end
end
local function promptPosition(prompt)
 local p=prompt.Parent if not p then return end
 if p:IsA("Attachment")then return p.WorldPosition elseif p:IsA("BasePart")then return p.Position elseif p:IsA("Model")then return p:GetPivot().Position end
end
local function register(x)
 if x:IsA("ProximityPrompt")and(x.Name=="RRLootPrompt"or string.find(string.lower(x.ActionText),"sell",1,true)or string.find(string.lower(x.ObjectText),"fence",1,true))then S.Prompts[x]=true end
 if x:IsA("Model")and x:GetAttribute("CarKey")then S.Vehicles[x]=true end
end
for _,x in ipairs(workspace:GetDescendants())do register(x)end
connect(workspace.DescendantAdded,register)
connect(workspace.DescendantRemoving,function(x)S.Prompts[x]=nil S.PromptCooldown[x]=nil S.Vehicles[x]=nil end)
local function bag()
 local cells=Loot.decode(Player:GetAttribute("RRInv"))local n=0 for _ in pairs(cells)do n+=1 end return cells,n
end
local function promptKind(p)
 local text=string.lower(p.ObjectText)
 if string.find(text,"fence",1,true)or string.find(string.lower(p.ActionText),"sell",1,true)then return "seller"end
 if p.Name=="RRLootPrompt"and p.ActionText~="Trade"then return "loot"end
 return "other"
end
local function farmStep()
 if not C.AutoFarm or not allowed()then return end
 local ch,h,root=character()local cells,count=bag()local selling=count>=C.SellSlots
 local best,position,dist=nil,nil,C.FarmRange
 for p in pairs(S.Prompts)do if p.Parent and p.Enabled and os.clock()-(S.PromptCooldown[p]or -100)>15 then
  local kind=promptKind(p)local crime=p.ActionText~="Search"and p.ActionText~="Take"and p.ActionText~="Open"
  if(selling and kind=="seller")or(not selling and kind=="loot"and(C.RobStores or not crime))then
   local pos=promptPosition(p)if pos then local d=(pos-root.Position).Magnitude if d<dist then best=p position=pos dist=d end end
  end
 end end
 if not best then return end
 if dist>math.max(3,best.MaxActivationDistance*.8)then
  local path=S.Path
  if S.PathTarget~=best or not path or os.clock()-(S.PathAt or 0)>3 then
   if not S.PathBusy then
    S.PathBusy=true S.PathTarget=best S.PathAt=os.clock()
    task.spawn(function()
     local ok,err=pcall(function()
      local route=game:GetService("PathfindingService"):CreatePath({AgentRadius=2,AgentHeight=6,AgentCanJump=true,WaypointSpacing=5})
      route:ComputeAsync(root.Position,position)
      if S.Alive and C.AutoFarm and S.PathTarget==best then S.Path=route.Status==Enum.PathStatus.Success and route:GetWaypoints()or nil S.PathIndex=2 end
     end)
     if not ok then record("path",err)end S.PathBusy=false
    end)
   end
  end
  path=S.Path local waypoint=path and path[S.PathIndex or 2]
  if waypoint and(root.Position-waypoint.Position).Magnitude<4 then S.PathIndex=(S.PathIndex or 2)+1 waypoint=path[S.PathIndex]end
  if waypoint and waypoint.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
  h:MoveTo(waypoint and waypoint.Position or position)
  if C.FarmStuck and S.FarmLastPosition and(root.Position-S.FarmLastPosition).Magnitude<.3 then h.Jump=true S.StuckUntil=os.clock()+.4 end S.FarmLastPosition=root.Position
 elseif not S.PromptBusy then
  S.PromptBusy=true
  task.spawn(function()
   local ok,err=pcall(function()
    if fireproximityprompt then fireproximityprompt(best,best.HoldDuration)else best:InputHoldBegin()task.wait(best.HoldDuration+.1)if best.Parent then best:InputHoldEnd()end end
   end)
   if not ok then record("farm",err)end S.PromptCooldown[best]=os.clock()S.PromptBusy=false
  end)
 end
end
connect(Inventory.OnClientEvent,function(kind,node,metadata,encoded)
 if not C.AutoFarm or not S.Alive or typeof(node)~="Instance"then return end
 local _,_,root=character()local position=node:IsA("BasePart")and node.Position or node:GetPivot().Position
 if not root or(root.Position-position).Magnitude>20 then return end
 if kind=="container"and type(encoded)=="string"then Inventory:FireServer("takeall",node)
 elseif kind=="fence"then
  local cells=bag()local slots={}for slot,id in pairs(cells)do local item=Loot.ITEMS[id]if id~="cash_1"and item and item.group~="gear"then table.insert(slots,slot)end end
  table.sort(slots)if #slots>0 then Inventory:FireServer("sell",node,slots)end
 end
end)
local lightingSaved={Brightness=Lighting.Brightness,ClockTime=Lighting.ClockTime,FogEnd=Lighting.FogEnd,FogStart=Lighting.FogStart}
local worldEntries={}
local function worldStep()
 for k,v in pairs(lightingSaved)do if C.CustomLighting and(k=="Brightness"or k=="ClockTime")then Lighting[k]=C[k]elseif C.RemoveFog and(k=="FogEnd"or k=="FogStart")then Lighting[k]=100000 else Lighting[k]=v end end
 local camera=workspace.CurrentCamera
 if C.CustomFOV then if S.FOVCamera~=camera then S.FOVCamera=camera S.FOVOriginal=camera.FieldOfView end camera.FieldOfView=C.FieldOfView
 elseif S.FOVCamera then if S.FOVCamera.Parent then S.FOVCamera.FieldOfView=S.FOVOriginal end S.FOVCamera=nil end
end
local function worldVisuals(camera,origin)
 local seen={}
 if C.LootESP then for p in pairs(S.Prompts)do if p.Parent and p.Enabled then
  local pos=promptPosition(p)if pos and(pos-origin).Magnitude<=C.LootDistance then
   seen[p]=true local label=worldEntries[p]if not label then label=create("TextLabel",{BackgroundTransparency=1,Size=UDim2.fromOffset(200,20),AnchorPoint=Vector2.new(.5,1),TextSize=12,Font=Enum.Font.GothamMedium,TextStrokeTransparency=.2},overlay)worldEntries[p]=label end
   local point,on=camera:WorldToViewportPoint(pos)label.Visible=on label.Position=UDim2.fromOffset(point.X,point.Y)label.Text=p.ObjectText.." ["..math.floor((pos-origin).Magnitude).."]"label.TextColor3=C.LootColor
  end
 end end end
 if C.VehicleESP then for model in pairs(S.Vehicles)do
  local body=model:FindFirstChild("Chassis")
  if body and(body.Position-origin).Magnitude<=C.ESPDistance then
   seen[model]=true local label=worldEntries[model]
   if not label then label=create("TextLabel",{BackgroundTransparency=1,Size=UDim2.fromOffset(200,20),AnchorPoint=Vector2.new(.5,1),TextSize=12,Font=Enum.Font.GothamMedium,TextStrokeTransparency=.2},overlay)worldEntries[model]=label end
   local point,on=camera:WorldToViewportPoint(body.Position)label.Visible=on label.Position=UDim2.fromOffset(point.X,point.Y)label.Text=model.Name.." ["..math.floor((body.Position-origin).Magnitude).."]"label.TextColor3=C.LootColor
  end
 end end
 for p,label in pairs(worldEntries)do if not seen[p]then label:Destroy()worldEntries[p]=nil end end
end
local function set(key,value)
 C[key]=value
 if key=="CustomModel"or key=="ModelPreset"then Appearance.Refresh()end
 if key=="FireRate"or key=="FireMultiplier"or key=="PunchSpeed"or key=="PunchMultiplier"or key=="InstantEquip"or key=="NoSway"then weaponSettings()end
 if key=="HitboxExpander"and not value then restoreHitboxes()end
 if key=="AutoFarm"and not value then S.PathTarget=nil S.Path=nil local _,h,root=character()if h and root then h:MoveTo(root.Position)end end
 if key=="Desync"and not value then restoreDesync()end
end
local function unload()
 if not S.Alive then return end S.Alive=false
 local _,h,root=character()if C.AutoFarm and h and root then h:MoveTo(root.Position)end
 restoreDesync()restoreMovement()restoreHitboxes()restorePatches()
 for _,c in ipairs(S.Connections)do c:Disconnect()end table.clear(S.Connections)
 Run:UnbindFromRenderStep("AxisRobRushRender")
 Appearance.Cleanup()PV.Cleanup()overlay:Destroy()
 for k,v in pairs(lightingSaved)do Lighting[k]=v end
 if S.FOVCamera and S.FOVCamera.Parent then S.FOVCamera.FieldOfView=S.FOVOriginal end
 if S.MouseUnlockCleanup then S.MouseUnlockCleanup()end
 if S.NativeUnload then pcall(S.NativeUnload,S.Library)end
 Env.AxisRobRushUnload=nil
end
Env.AxisRobRushUnload=unload
local ok,ui=pcall(function()return assert(loadstring(Sources.UI))()({Config=C,State=S,Connect=connect,Set=set,Unload=unload,Flip=flip})end)
if not ok then unload()error(ui,0)end
S.Library=ui.Library S.Window=ui.Window S.NativeUnload=ui.NativeUnload
guarded("native discovery",discover)
connect(Input.JumpRequest,function()if C.InfiniteJump and allowed()then local _,h=character()if h then h:ChangeState(Enum.HumanoidStateType.Jumping)end end end)
connect(Player.CharacterAdded,function()
 restoreDesync()restoreMovement()S.Path=nil S.PathTarget=nil S.FarmLastPosition=nil S.DiedAt=nil
end)
local slow=0 local farmClock=0
connect(Run.PreSimulation,function(dt)guarded("movement",movement,dt)guarded("vehicles",vehicleStep,dt)end)
connect(Run.PostSimulation,restoreDesync)
connect(Run.Heartbeat,function(dt)
 slow+=dt farmClock+=dt
 if slow>=.2 then slow=0 guarded("actors",actorRefresh)guarded("hitboxes",hitboxes)guarded("world",worldStep)
  if C.AutoRespawn and CharacterEvent and os.clock()-(S.LastRespawn or 0)>2 then
   local ch,h=character()local waitFor=Player:GetAttribute("RRRespawnWait")or 1
   if h and h.Health<=0 then S.DiedAt=S.DiedAt or os.clock()if os.clock()-S.DiedAt>=waitFor then CharacterEvent:FireServer("respawn")S.LastRespawn=os.clock()end else S.DiedAt=nil end
  end
 end
 if farmClock>=.5 then farmClock=0 guarded("farm",farmStep)end
end)
Run:BindToRenderStep("AxisRobRushRender",Enum.RenderPriority.Camera.Value+2,function(dt)
 guarded("combat",combatStep,dt)
 guarded("visuals",function()
  local camera=workspace.CurrentCamera local _,_,root=character()if not camera or not root then return end
  PV.Render(camera,root.Position)Appearance.Step()
  fov.Visible=C.FOVCircle fov.Position=UDim2.fromOffset(camera.ViewportSize.X/2,camera.ViewportSize.Y/2)fov.Size=UDim2.fromOffset(C.Radius*2,C.Radius*2)fovStroke.Color=C.FOVColor
  crosshair.Visible=C.Crosshair crosshair.Position=fov.Position crosshair.TextSize=C.CrosshairSize*3 crosshair.TextColor3=C.MarkerColor
  marker.Visible=false if C.AimMarker then local t=target("Silent",C.SilentPart,C.SilentDistance,C.SilentFOV)if t then local p,on=camera:WorldToViewportPoint(t.Position)marker.Position=UDim2.fromOffset(p.X,p.Y)marker.Visible=on markerStroke.Color=C.MarkerColor end end
  if os.clock()-(S.WorldVisualAt or 0)>=.08 then S.WorldVisualAt=os.clock()worldVisuals(camera,root.Position)end
 end)
end)
actorRefresh()weaponSettings()
assert(loadstring(Sources.Teleport))()({State=S,Environment=Env,Sources=Sources,GameId=game.GameId,Player=Player,
 TeleportService=game:GetService("TeleportService"),Connect=connect,
 Flush=function()if S.Library.FlushAutosave then S.Library:FlushAutosave()end end})
return {Config=C,State=S,Unload=unload}

]====]
}
return assert(loadstring(Sources.Core,"AxisRobRush"))(Sources)
