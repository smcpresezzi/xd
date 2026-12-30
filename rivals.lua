local players=game:GetService("Players")
local run_service=game:GetService("RunService")
local input_service=game:GetService("UserInputService")
local replicated=game:GetService("ReplicatedStorage")
local lighting=game:GetService("Lighting")
local debris=game:GetService("Debris")
local network_client=game:GetService("NetworkClient")
local http_service=game:GetService("HttpService")
local local_player=players.LocalPlayer

local function get_env()
    return (type(getgenv)=="function"and getgenv())or _G
end

local env=get_env()
if env.AxisRivalsCleanup then pcall(env.AxisRivalsCleanup)end

local TP_PAYLOAD=[==[
if not game:IsLoaded()then game.Loaded:Wait()end
if game.GameId~=6035872082 then return end
local plrs=game:GetService("Players")
local lp=plrs.LocalPlayer or plrs.PlayerAdded:Wait()
local pg=lp:WaitForChild("PlayerGui",15)
local lt=game:GetService("Lighting")
local t0=os.clock()
while pg and(pg:FindFirstChild("LoadingScreen")or lt:FindFirstChild("LoadingScreen"))and os.clock()-t0<15 do task.wait(.25)end
if os.clock()-t0>1 then task.wait(1)end
local e=(type(getgenv)=="function"and getgenv())or _G
if e.AxisRivalsQueuedRanJob==game.JobId then return end
e.AxisRivalsQueuedRanJob=game.JobId
local ok=pcall(function()
    local path=(isfile and isfile("rivals.lua")and "rivals.lua")
        or(isfile and isfile("axisscript/rivals.lua")and "axisscript/rivals.lua")
        or(isfile and isfile("axis/rivals.lua")and "axis/rivals.lua")
    local src=path and readfile and readfile(path)
        or game:HttpGet("https://raw.githubusercontent.com/lofaif1234/axisui/main/login-loader.lua",true)
    local fn=src and loadstring(src,"AxisRivalsTP")
    if fn then fn()end
end)
if not ok then e.AxisRivalsQueuedRanJob=nil end
]==]

local queue_teleport=queue_on_teleport or queueonteleport or(syn and syn.queue_on_teleport)
local function ensure_tp_queued()
    if type(queue_teleport)=="function"and env.AxisRivalsQueuedJob~=game.JobId then
        if pcall(queue_teleport,TP_PAYLOAD)then env.AxisRivalsQueuedJob=game.JobId end
    end
end
ensure_tp_queued()

local Sources={
    UI=[=[
return function(context)
    local config=context.Config
    local state=context.State
    local uiSource=game:HttpGet("https://raw.githubusercontent.com/lofaif1234/axisui/main/source/library.lua")
    local library=assert(loadstring(uiSource))()
    local playerGui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local input=game:GetService("UserInputService")
    local runService=game:GetService("RunService")
    local mouseBehavior=input.MouseBehavior
    local mouseIcon=input.MouseIconEnabled
    local uiParent=(gethui and gethui())or game:GetService("CoreGui")
    library.Holder.Instance.Parent=uiParent
    library.UnusedHolder.Instance.Parent=uiParent
    local logo=library.Folders.Assets.."/axis-logo.png"
    local hasLogo=isfile and isfile(logo)
    if not hasLogo and isfile and writefile then
        task.spawn(function()pcall(function()writefile(logo,game:HttpGet("https://raw.githubusercontent.com/lofaif1234/axisui/main/assets/axis-logo.png"))end)end)
    end
    library.MenuKeybind=tostring(Enum.KeyCode.RightShift)
    local window=library:Window({Name="",SubName="",Logo=(getcustomasset and hasLogo)and getcustomasset(logo)or "",Wordmark=true})
    local previousBehavior=mouseBehavior
    local previousIcon=mouseIcon
    local function syncMouse()
        if input.TouchEnabled and not input.MouseEnabled then return end
        if not window.IsOpen and previousBehavior==nil then return end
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
    runService:BindToRenderStep("AxisRivalsMouseUnlock",Enum.RenderPriority.Camera.Value+1,syncMouse)
    state.MouseUnlockCleanup=function()
        runService:UnbindFromRenderStep("AxisRivalsMouseUnlock")
        window.IsOpen=false
        syncMouse()
    end

    local controls={}
    local bindsReady=false
    local bound={SilentAim=true,Aimbot=true,Triggerbot=true,MeleeAura=true,Ragebot=true,AntiAim=true,FakeLag=true,KnifeRage=true,SpeedBoost=true,Fly=true,NoClip=true,BunnyHop=true}
    local function toggle(section,key,name,color)
        local control=section:Toggle({Name=name,Flag="AR_"..key,Default=config[key],Callback=function(value)context.Set(key,value)end})
        controls[key]=control
        if bound[key]then
            control:GetBind({Flag="AR_"..key.."Key",Default=Enum.KeyCode.Backspace,Mode="Toggle",Callback=function(value)
                if bindsReady and not library.RestoringConfig then control:Set(value)end
            end})
        end
        if color then
            control:Colorpicker({Flag="AR_"..color,Default=config[color],Alpha=1,Callback=function(value)context.Set(color,value)end})
        end
        return control
    end
    local function slider(section,key,name,minimum,maximum,step)
        local control=section:Slider({Name=name,Flag="AR_"..key,Default=config[key],Min=minimum,Max=maximum,Decimals=step or 1,Callback=function(value)context.Set(key,value)end})
        controls[key]=control
    end
    local function dropdown(section,key,name,items)
        local control=section:Dropdown({Name=name,Flag="AR_"..key,Default=config[key],Items=items,Callback=function(value)context.Set(key,value)end})
        controls[key]=control
    end

    local combat=window:Page({Name="Combat",Icon="134242818164054"})
    local silent=combat:Section({Name="Silent Aim",Side=1})
    toggle(silent,"SilentAim","Enabled")
    slider(silent,"SilentAimFOV","FOV",20,500,5)
    toggle(silent,"ShowSilentFOV","Show FOV","SilentFOVColor")
    slider(silent,"HitChance","Hit chance %",1,100,1)
    dropdown(silent,"TargetPart","Target part",{"Head","HumanoidRootPart","UpperTorso","Closest"})
    toggle(silent,"TeamCheck","Team check")
    toggle(silent,"WallCheck","Wall check")
    toggle(silent,"AvoidDeflect","Avoid katana deflect")
    toggle(silent,"RiotShieldCheck","Riot shield check")
    toggle(silent,"ShootingRangeDummies","Target range dummies")

    local aim=combat:Section({Name="Aimbot & Trigger",Side=2})
    toggle(aim,"Aimbot","Aimbot")
    slider(aim,"AimbotFOV","Aimbot FOV",20,500,5)
    toggle(aim,"ShowAimbotFOV","Show aimbot FOV","AimbotFOVColor")
    slider(aim,"AimbotSmooth","Smoothing",1,20,.5)
    toggle(aim,"AimbotAlways","Always aim")
    toggle(aim,"AimbotPrediction","Velocity prediction")
    toggle(aim,"Triggerbot","Triggerbot")
    slider(aim,"TriggerbotDelay","Trigger delay (ms)",0,300,10)
    toggle(aim,"MeleeAura","Melee aura")
    slider(aim,"MeleeRange","Melee range",4,20,1)

    local rage=window:Page({Name="Rage",Icon="134242818164054"})
    local rbot=rage:Section({Name="Ragebot & Wallbang",Side=1})
    toggle(rbot,"Ragebot","Ragebot")
    dropdown(rbot,"RagePriority","Priority",{"Distance","Lowest Health","Crosshair"})
    slider(rbot,"RageFireDelay","Fire delay (ms)",50,300,10)
    toggle(rbot,"BulletManipulation","Bullet manipulation")
    slider(rbot,"ManipulationRange","Manipulation range",4,24,1)
    toggle(rbot,"MagicBullet","Teleport kill (above/below)")
    dropdown(rbot,"TeleportMode","Teleport side",{"Above","Below"})
    slider(rbot,"TeleportOffset","Teleport offset",4,20,1)
    toggle(rbot,"RapidFire","Rapid fire")
    toggle(rbot,"NoRecoil","No recoil")
    toggle(rbot,"NoSpread","No spread")
    local aa=rage:Section({Name="Anti-Aim & Exploits",Side=2})
    toggle(aa,"AntiAim","Anti-aim")
    dropdown(aa,"AntiAimMode","Mode",{"Spin","Jitter","Backwards"})
    slider(aa,"SpinSpeed","Spin speed",5,60,1)
    slider(aa,"JitterAngle","Jitter angle",15,180,5)
    toggle(aa,"Desync","Desync (void spam)")
    slider(aa,"DesyncDepth","Desync depth",2,14,.5)
    toggle(aa,"ServerVisualizer","Server pos visualizer","ServerVisColor")
    toggle(aa,"FakeLag","Fake lag")
    slider(aa,"FakeLagChoke","Choke frames",1,15,1)
    toggle(aa,"KnifeRage","Knife rage")

    local visuals=window:Page({Name="Visuals",Icon="100033680381365"})
    local esp=visuals:Section({Name="Players",Side=1})
    toggle(esp,"PlayerESP","Boxes","EnemyColor")
    toggle(esp,"SkeletonESP","Skeleton","SkeletonColor")
    toggle(esp,"PlayerNames","Names","NameColor")
    toggle(esp,"PlayerHealth","Health","HealthColor")
    toggle(esp,"PlayerDistance","Distance","DistanceColor")
    toggle(esp,"WeaponESP","Weapon","WeaponColor")
    toggle(esp,"PlayerTracers","Tracers","TracerColor")
    toggle(esp,"ShowTeammates","Teammates","TeamColor")
    slider(esp,"ESPDistance","Max distance",50,2000,50)

    local chams=visuals:Section({Name="Chams & Screen",Side=2})
    toggle(chams,"PlayerChams","Chams","ChamsColor")
    toggle(chams,"ChamsVisibleOnly","Visible only")
    toggle(chams,"GunChams","Gun chams","GunChamsColor")
    dropdown(chams,"GunChamsMaterial","Gun material",{"ForceField","Neon","SmoothPlastic","Glass"})
    toggle(chams,"HandChams","Hand chams","HandChamsColor")
    dropdown(chams,"HandChamsMaterial","Hand material",{"ForceField","Neon","SmoothPlastic","Glass"})
    toggle(chams,"Crosshair","Crosshair","CrosshairColor")
    slider(chams,"CrosshairSize","Crosshair size",4,24,1)
    slider(chams,"CrosshairGap","Crosshair gap",2,16,1)
    toggle(chams,"Hitmarker","Hitmarker","HitmarkerColor")
    toggle(chams,"HitSound","Hit sound")
    toggle(chams,"BulletTracers","Bullet tracers","BulletTracerColor")
    slider(chams,"BulletTracerTime","Tracer lifetime",.2,2,.1)

    local world=window:Page({Name="World",Icon="100033680381365"})
    local skySec=world:Section({Name="Sky & Lighting",Side=1})
    toggle(skySec,"CustomSky","Custom sky")
    dropdown(skySec,"SkyPreset","Sky preset",{"Night","Purple Nebula","Sunset","Galaxy","Void","Clear"})
    toggle(skySec,"Fullbright","Fullbright")
    toggle(skySec,"NoShadows","No shadows")
    toggle(skySec,"CustomTime","Custom time")
    slider(skySec,"TimeOfDay","Time of day",0,24,.5)
    local envSec=world:Section({Name="Fog, Tint & Rain",Side=2})
    toggle(envSec,"CustomFog","Custom fog","FogColor")
    slider(envSec,"FogStart","Fog start",0,500,10)
    slider(envSec,"FogEnd","Fog end",50,2500,50)
    toggle(envSec,"NoFog","No fog")
    toggle(envSec,"WorldTint","World tint","WorldTintColor")
    toggle(envSec,"Rain","Rain","RainColor")
    slider(envSec,"RainIntensity","Rain intensity",1,5,1)

    local misc=window:Page({Name="Misc",Icon="7733799969"})
    local move=misc:Section({Name="Movement",Side=1})
    toggle(move,"SpeedBoost","Speed boost")
    slider(move,"SpeedMultiplier","Speed multiplier",1,2.5,.05)
    toggle(move,"BunnyHop","Bunny hop")
    toggle(move,"InfiniteJump","Infinite jump")
    toggle(move,"JumpBoost","Jump boost")
    slider(move,"JumpPower","Extra jump velocity",5,60,1)
    toggle(move,"Fly","Fly")
    slider(move,"FlySpeed","Fly speed",20,150,5)
    toggle(move,"NoClip","NoClip")

    local extra=misc:Section({Name="Camera & Utility",Side=2})
    toggle(extra,"CameraFOV","Custom FOV")
    slider(extra,"CameraFOVValue","FOV value",60,120,1)
    toggle(extra,"ThirdPerson","Third person")
    toggle(extra,"AntiFlash","Anti flash")
    toggle(extra,"UnlockCosmetics","Unlock cosmetics")
    toggle(extra,"AutoRematch","Auto rematch")
    toggle(extra,"AutoPlayAgain","Auto play again")
    dropdown(extra,"SpoofDevice","Device spoofer",{"Off","PC","Mobile","Console","VR"})
    extra:Button({Name="Claim free rewards",Callback=function()context.ClaimRewards()end})

    if input.TouchEnabled then
        local touch=misc:Section({Name="Mobile",Side=1})
        toggle(touch,"MobileActions","Quick action dock")
        slider(touch,"MobileActionScale","Dock scale",.7,1.4,.05)
        slider(touch,"MobileActionX","Dock X %",5,95,1)
        slider(touch,"MobileActionY","Dock Y %",5,95,1)
        local choices={"Off","Silent aim","Aimbot","Triggerbot","Ragebot","Melee aura","Knife rage","Speed boost","Fly","NoClip","Third person"}
        for i=1,4 do dropdown(touch,"MobileSlot"..i,"Slot "..i,choices)end
    end

    library:CreateSettingsPage(window)
    local settings=window.Pages[#window.Pages]:Section({Name="Session",Side=2})
    settings:Label("Menu key: RightShift")
    settings:Button({Name="Disable all",Callback=function()
        for key,control in pairs(controls)do if typeof(config[key])=="boolean"then control:Set(false)end end
    end})
    local nativeUnload=library.Unload
    function library:Unload()
        if state.Alive then context.Unload()else nativeUnload(self)end
    end

    local function updateBlocker(gui,button)
        if button.Parent then button.Modal=gui.Enabled and window.IsOpen end
    end
    local blockers={}
    for _,gui in ipairs(library.Holder.Instance.Parent:GetChildren())do
        if gui:IsA("ScreenGui")and gui.Name=="AxisBindModal"then
            local button=gui:FindFirstChild("Backdrop")
            if button then
                blockers[gui]=button
                context.Connect(gui:GetPropertyChangedSignal("Enabled"),function()updateBlocker(gui,button)end)
                updateBlocker(gui,button)
            end
        end
    end
    context.Connect(window.Items.MainFrame.Instance:GetPropertyChangedSignal("Visible"),function()
        for gui,button in pairs(blockers)do updateBlocker(gui,button)end
    end)

    if input.TouchEnabled then
        local mobile=Instance.new("ScreenGui")
        mobile.Name="AxisRivalsMobile"
        mobile.ResetOnSpawn=false
        mobile.IgnoreGuiInset=false
        mobile.DisplayOrder=150
        mobile.Parent=playerGui
        state.MobileGui=mobile

        local menuBtn=Instance.new("TextButton")
        menuBtn.Name="MenuToggle"
        menuBtn.Size=UDim2.fromOffset(66,30)
        menuBtn.Position=UDim2.new(0,12,0,12)
        menuBtn.BackgroundColor3=library.Theme.Background
        menuBtn.BorderSizePixel=0
        menuBtn.TextColor3=library.Theme.Text
        menuBtn.TextSize=12
        menuBtn.Font=Enum.Font.GothamSemibold
        menuBtn.Text="Menu"
        menuBtn.Parent=mobile
        local mc=Instance.new("UICorner")
        mc.CornerRadius=UDim.new(0,6)
        mc.Parent=menuBtn
        context.Connect(menuBtn.Activated,function()window:SetOpen(not window.IsOpen)end)

        local dock=Instance.new("Frame")
        dock.AnchorPoint=Vector2.zero
        dock.BackgroundColor3=library.Theme.Background
        dock.BorderSizePixel=0
        dock.Parent=mobile
        local dc=Instance.new("UICorner")
        dc.CornerRadius=UDim.new(0,6)
        dc.Parent=dock
        local layout=Instance.new("UIListLayout")
        layout.FillDirection=Enum.FillDirection.Horizontal
        layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
        layout.VerticalAlignment=Enum.VerticalAlignment.Center
        layout.Padding=UDim.new(0,4)
        layout.Parent=dock

        local assignments={
            ["Silent aim"]="SilentAim",Aimbot="Aimbot",Triggerbot="Triggerbot",Ragebot="Ragebot",
            ["Melee aura"]="MeleeAura",["Knife rage"]="KnifeRage",["Speed boost"]="SpeedBoost",
            Fly="Fly",NoClip="NoClip",["Third person"]="ThirdPerson",
        }
        local buttons={}
        for slot=1,4 do
            local btn=Instance.new("TextButton")
            btn.Name="Slot"..slot
            btn.Size=UDim2.fromOffset(62,34)
            btn.BackgroundColor3=library.Theme.Element
            btn.BorderSizePixel=0
            btn.TextColor3=library.Theme.Text
            btn.TextSize=11
            btn.Font=Enum.Font.GothamMedium
            btn.Text=""
            btn.Parent=dock
            local bc=Instance.new("UICorner")
            bc.CornerRadius=UDim.new(0,5)
            bc.Parent=btn
            buttons[slot]=btn
            context.Connect(btn.Activated,function()
                local selected=assignments[config["MobileSlot"..slot]]
                local control=selected and controls[selected]
                if control then control:Set(not config[selected])end
            end)
        end

        local elapsed=0
        context.Connect(runService.Heartbeat,function(dt)
            if not state.Alive then return end
            elapsed+=dt
            if elapsed<.2 then return end
            elapsed=0
            local count=0
            for slot=1,4 do
                if assignments[config["MobileSlot"..slot]]then count+=1 end
            end
            local cam=workspace.CurrentCamera
            local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
            local scale=math.clamp(config.MobileActionScale or 1,.7,1.4)
            local bw,bh=math.floor(62*scale),math.floor(34*scale)
            local w=math.max(1,count)*(bw+4)+6
            local h=bh+8
            local x=math.clamp(math.floor(vp.X*(config.MobileActionX or 82)/100-w*.5),4,math.max(4,vp.X-w-4))
            local y=math.clamp(math.floor(vp.Y*(config.MobileActionY or 16)/100),4,math.max(4,vp.Y-h-4))
            dock.Visible=config.MobileActions and count>0
            dock.Position=UDim2.fromOffset(x,y)
            dock.Size=UDim2.fromOffset(w,h)
            for slot=1,4 do
                local label=config["MobileSlot"..slot]
                local selected=assignments[label]
                local btn=buttons[slot]
                btn.Visible=selected~=nil
                btn.Size=UDim2.fromOffset(bw,bh)
                btn.BackgroundColor3=selected and config[selected]and library.Theme.Accent or library.Theme.Element
                btn.Text=label or ""
            end
        end)
    end

    if window.Init then window:Init()end
    bindsReady=true
    return {Library=library,Window=window,Controls=controls}
end
]=],
}

local config={
    SilentAim=false,SilentAimFOV=160,ShowSilentFOV=false,SilentFOVColor=Color3.fromRGB(65,155,255),
    HitChance=100,TargetPart="Head",TeamCheck=true,WallCheck=true,AvoidDeflect=true,RiotShieldCheck=true,ShootingRangeDummies=false,
    Aimbot=false,AimbotFOV=140,ShowAimbotFOV=false,AimbotFOVColor=Color3.fromRGB(255,95,95),
    AimbotSmooth=6,AimbotAlways=true,AimbotPrediction=true,Triggerbot=false,TriggerbotDelay=40,MeleeAura=false,MeleeRange=12,
    Ragebot=false,RagePriority="Distance",RageFireDelay=120,BulletManipulation=false,ManipulationRange=14,
    MagicBullet=false,TeleportMode="Above",TeleportOffset=8,RapidFire=false,NoRecoil=false,NoSpread=false,
    AntiAim=false,AntiAimMode="Spin",SpinSpeed=28,JitterAngle=90,Desync=false,DesyncDepth=6,
    ServerVisualizer=false,ServerVisColor=Color3.fromRGB(0,170,255),FakeLag=false,FakeLagChoke=6,KnifeRage=false,
    PlayerESP=false,SkeletonESP=false,PlayerNames=false,PlayerHealth=false,PlayerDistance=false,WeaponESP=false,PlayerTracers=false,
    ShowTeammates=false,ESPDistance=1000,
    EnemyColor=Color3.fromRGB(255,85,85),SkeletonColor=Color3.new(1,1,1),NameColor=Color3.new(1,1,1),
    HealthColor=Color3.fromRGB(90,255,130),DistanceColor=Color3.new(1,1,1),WeaponColor=Color3.fromRGB(255,210,95),
    TracerColor=Color3.fromRGB(65,155,255),TeamColor=Color3.fromRGB(90,200,255),
    PlayerChams=false,ChamsVisibleOnly=false,ChamsColor=Color3.fromRGB(65,155,255),
    GunChams=false,GunChamsColor=Color3.fromRGB(65,155,255),GunChamsMaterial="ForceField",
    HandChams=false,HandChamsColor=Color3.fromRGB(255,255,255),HandChamsMaterial="ForceField",
    Crosshair=false,CrosshairColor=Color3.new(1,1,1),CrosshairSize=8,CrosshairGap=4,
    Hitmarker=false,HitmarkerColor=Color3.new(1,1,1),HitSound=false,
    BulletTracers=false,BulletTracerColor=Color3.fromRGB(65,155,255),BulletTracerTime=.8,
    SpeedBoost=false,SpeedMultiplier=1.35,BunnyHop=false,InfiniteJump=false,JumpBoost=false,JumpPower=20,Fly=false,FlySpeed=60,NoClip=false,
    CameraFOV=false,CameraFOVValue=90,ThirdPerson=false,
    CustomSky=false,SkyPreset="Night",Fullbright=false,NoShadows=false,
    CustomFog=false,FogColor=Color3.fromRGB(115,145,195),FogStart=40,FogEnd=600,
    WorldTint=false,WorldTintColor=Color3.fromRGB(140,185,255),NoFog=false,CustomTime=false,TimeOfDay=14,
    Rain=false,RainColor=Color3.fromRGB(185,215,255),RainIntensity=3,
    MobileActions=true,MobileActionScale=1,MobileActionX=82,MobileActionY=16,
    MobileSlot1="Silent aim",MobileSlot2="Aimbot",MobileSlot3="Speed boost",MobileSlot4="Third person",
    AntiFlash=true,UnlockCosmetics=false,
    AutoRematch=false,AutoPlayAgain=false,SpoofDevice="Off",
}

local state={
    Alive=true,Connections={},Errors={},Target=nil,RageTarget=nil,Chams={},Esp={},
    TriggerAt=0,MeleeAt=0,RageAt=0,RageFiring=false,ShotWindow=0,SpinYaw=0,JitterFlip=1,ChokeTick=0,
    OriginalWalkSpeed=nil,OriginalFOV=nil,OriginalAutoRotate=nil,DesyncCF=nil,
    FlyBV=nil,FlyBG=nil,CosmeticsDone=false,CosmeticsBackup=nil,
    CameraCtrl=nil,FighterCtrl=nil,DuelCtrl=nil,EspDirty=false,ChamsDirty=false,FOVBound=false,
    HookedFighters=setmetatable({},{__mode="k"}),
    HandledDuels=setmetatable({},{__mode="k"}),
    UtilMod=nil,OrigUtilRaycast=nil,OrigRepControls=nil,GunOrig={},
    VMOrig=setmetatable({},{__mode="k"}),LightOrig=nil,OrigCamZoom=nil,MobileGui=nil,
    OrigSky=nil,CustomSkyObj=nil,RainPart=nil,RainEmitter=nil,LastRain=0,
    Skins={},Emotes={},RealSkins={},RealEmotes={},PrevHealths={},
    CosLib=nil,PDC=nil,EqMod=nil,VMMod=nil,ECMod=nil,ItemLib=nil,
    OrigOwns=nil,OrigOwnsAny=nil,OrigVMGet=nil,OrigSelectCos=nil,OrigEquipEmote=nil,OrigUseEmote=nil,
    ApplyingCos=false,LastSlow=0,LastVM=0,LastWorld=0,LastRageScan=0,HitUntil=0,JumpHum=nil,JumpConn=nil,
    ServerVis=nil,ServerVisBox=nil,WorldGuard=false,
}

local ray_params=RaycastParams.new()
ray_params.FilterType=Enum.RaycastFilterType.Exclude
ray_params.IgnoreWater=true

local function connect(signal,fn)
    local c=signal:Connect(fn)
    state.Connections[#state.Connections+1]=c
    return c
end

local function guarded(name,fn,...)
    local ok,res=pcall(fn,...)
    if not ok then state.Errors[name]=tostring(res)end
    return ok,res
end

local function req_mod(inst)
    if not inst then return nil end
    local ok,m=pcall(require,inst)
    if setthreadidentity then pcall(setthreadidentity,8)end
    return ok and m or nil
end

local function local_char()return local_player.Character end
local function local_root()local c=local_char()return c and c:FindFirstChild("HumanoidRootPart")end
local function local_hum()local c=local_char()return c and c:FindFirstChildOfClass("Humanoid")end

local function is_enemy(player)
    if player==local_player then return false end
    if not config.TeamCheck then return true end
    local mine,theirs=local_player:GetAttribute("TeamID"),player:GetAttribute("TeamID")
    if mine~=nil and theirs~=nil then return mine~=theirs end
    if local_player.Team and player.Team and local_player.Team==player.Team then return false end
    return true
end

local function is_deflecting(char)
    if not char then return false end
    if char:GetAttribute("Deflecting")==true then return true end
    for _,d in ipairs(char:GetChildren())do
        if d.Name=="Deflecting"or d.Name=="DeflectEffect"then return true end
    end
    return false
end

local function shield_blocks(targetPos,origin)
    local char=local_char()
    ray_params.FilterDescendantsInstances=char and{char}or{}
    local hit=workspace:Raycast(origin,(targetPos-origin),ray_params)
    if hit and hit.Instance and string.lower(hit.Instance.Name):find("shield")then return true end
    return false
end

local function visible_to_camera(targetPos,char)
    local cam=workspace.CurrentCamera
    if not cam then return false end
    local origin=cam.CFrame.Position
    local myChar=local_char()
    ray_params.FilterDescendantsInstances=myChar and{cam,myChar}or{cam}
    local hit=workspace:Raycast(origin,targetPos-origin,ray_params)
    return not hit or hit.Instance:IsDescendantOf(char)
end

local function pick_part(char)
    if config.TargetPart=="Closest"then
        local cam=workspace.CurrentCamera
        if not cam then return char:FindFirstChild("Head")or char:FindFirstChild("HumanoidRootPart")end
        local vp=cam.ViewportSize*.5
        local best,bestD=nil,math.huge
        for _,name in ipairs({"Head","UpperTorso","HumanoidRootPart"})do
            local p=char:FindFirstChild(name)
            if p and p:IsA("BasePart")then
                local s,on=cam:WorldToViewportPoint(p.Position)
                if on then
                    local d=(Vector2.new(s.X,s.Y)-vp).Magnitude
                    if d<bestD then best,bestD=p,d end
                end
            end
        end
        return best
    end
    return char:FindFirstChild(config.TargetPart)or char:FindFirstChild("Head")or char:FindFirstChild("HumanoidRootPart")
end

local DUMMY_NAMES={Dummy=true,["DPS Dummy"]=true}

local function collect_targets(out)
    for _,pl in ipairs(players:GetPlayers())do
        if is_enemy(pl)and pl.Character then
            local char=pl.Character
            local hum=char:FindFirstChildOfClass("Humanoid")
            local part=pick_part(char)
            if hum and hum.Health>0 and part and not char:FindFirstChildOfClass("ForceField")then
                if not(config.AvoidDeflect and is_deflecting(char))then
                    out[#out+1]={Player=pl,Character=char,Part=part,Humanoid=hum}
                end
            end
        end
    end
    if config.ShootingRangeDummies then
        local range=workspace:FindFirstChild("ShootingRangeEntities")
        local myRoot=local_root()
        if range and myRoot then
            for _,m in ipairs(range:GetChildren())do
                if DUMMY_NAMES[m.Name]then
                    local hum=m:FindFirstChildOfClass("Humanoid")
                    local part=pick_part(m)
                    if hum and hum.Health>0 and part and(part.Position-myRoot.Position).Magnitude<250 then
                        out[#out+1]={Character=m,Part=part,Humanoid=hum}
                    end
                end
            end
        end
    end
    return out
end

local function get_target(fovRadius,wallCheck)
    local cam=workspace.CurrentCamera
    local myRoot=local_root()
    if not cam or not myRoot then return nil end
    local center=cam.ViewportSize*.5
    local best,bestDist=nil,fovRadius
    for _,t in ipairs(collect_targets({}))do
        local scr,on=cam:WorldToViewportPoint(t.Part.Position)
        if on then
            local d=(Vector2.new(scr.X,scr.Y)-center).Magnitude
            if d<=bestDist then
                local okWall=not wallCheck or visible_to_camera(t.Part.Position,t.Character)
                local okShield=not config.RiotShieldCheck or not shield_blocks(t.Part.Position,cam.CFrame.Position)
                if okWall and okShield then
                    bestDist=d
                    best=t
                end
            end
        end
    end
    return best
end

local function get_rage_target()
    local now=os.clock()
    if now-state.LastRageScan<.08 then
        local t=state.RageTarget
        if t and t.Part and t.Part.Parent and t.Humanoid and t.Humanoid.Health>0 then return t end
        return nil
    end
    state.LastRageScan=now
    local cam=workspace.CurrentCamera
    local myRoot=local_root()
    if not cam or not myRoot then state.RageTarget=nil return nil end
    local center=cam.ViewportSize*.5
    local best,bestScore=nil,math.huge
    for _,t in ipairs(collect_targets({}))do
        local dist=(t.Part.Position-myRoot.Position).Magnitude
        local vis=config.MagicBullet or config.BulletManipulation or visible_to_camera(t.Part.Position,t.Character)
        if vis then
            local score=dist
            if config.RagePriority=="Lowest Health"then
                score=t.Humanoid.Health
            elseif config.RagePriority=="Crosshair"then
                local scr,on=cam:WorldToViewportPoint(t.Part.Position)
                score=on and(Vector2.new(scr.X,scr.Y)-center).Magnitude or(1e6+dist)
            end
            if score<bestScore then
                bestScore=score
                best=t
            end
        end
    end
    state.RageTarget=best
    return best
end

local function find_manip_origin(baseOrigin,targetPos,char)
    local myChar=local_char()
    ray_params.FilterDescendantsInstances=myChar and{workspace.CurrentCamera,myChar}or{workspace.CurrentCamera}
    local direct=workspace:Raycast(baseOrigin,targetPos-baseOrigin,ray_params)
    if not direct or direct.Instance:IsDescendantOf(char)then return baseOrigin end
    local r=config.ManipulationRange
    local offsets={
        Vector3.new(r,0,0),Vector3.new(-r,0,0),Vector3.new(0,r*.6,0),Vector3.new(0,0,r),Vector3.new(0,0,-r),
        Vector3.new(r*.7,r*.4,0),Vector3.new(-r*.7,r*.4,0),Vector3.new(0,r*.4,r*.7),Vector3.new(0,r*.4,-r*.7),
    }
    for _,off in ipairs(offsets)do
        local cand=baseOrigin+off
        local stepHit=workspace:Raycast(baseOrigin,off,ray_params)
        if not stepHit then
            local shotHit=workspace:Raycast(cand,targetPos-cand,ray_params)
            if not shotHit or shotHit.Instance:IsDescendantOf(char)then return cand end
        end
    end
    return nil
end

local function spawn_tracer(fromPos,toPos)
    if not config.BulletTracers then return end
    local dist=(toPos-fromPos).Magnitude
    if dist<.5 then return end
    local part=Instance.new("Part")
    part.Anchored=true part.CanCollide=false part.CanQuery=false part.CanTouch=false
    part.Material=Enum.Material.Neon part.Color=config.BulletTracerColor
    part.Size=Vector3.new(.08,.08,dist)
    part.CFrame=CFrame.lookAt(fromPos,toPos)*CFrame.new(0,0,-dist*.5)
    part.Parent=workspace
    debris:AddItem(part,config.BulletTracerTime)
end

local function fighter_alive(f)
    if not f or type(f.IsAlive)~="function"then return false end
    local ok,v=pcall(f.IsAlive,f)
    return ok and v==true
end

local function is_holding_gun(f)
    local it=f and f.EquippedItem
    return it and type(it.Info)=="table"and it.Info.Type=="Gun"
end

local function hook_fighter(lf)
    if not lf or state.HookedFighters[lf]then return end
    local mt=getmetatable(lf)
    local orig=mt and mt.__index and mt.__index.Input
    if type(orig)~="function"then return end
    state.HookedFighters[lf]=true
    lf.Input=function(self,action,...)
        if state.Alive and action=="StartShooting"and fighter_alive(self)and is_holding_gun(self)then
            state.ShotWindow=os.clock()+.08
            local root=local_root()
            local cam=workspace.CurrentCamera
            local savedReal=state.DesyncCF
            if(config.SilentAim or config.Ragebot)and(config.Ragebot or math.random(1,100)<=config.HitChance)then
                local target=(config.Ragebot and state.RageTarget)or(config.Ragebot and get_rage_target()or get_target(config.SilentAimFOV,config.WallCheck))
                if target and target.Part and target.Humanoid and target.Humanoid.Health>0 and cam then
                    local oldCam=cam.CFrame
                    if config.MagicBullet and root then
                        local dy=config.TeleportMode=="Below"and -config.TeleportOffset or config.TeleportOffset
                        local srvCF=CFrame.new(target.Part.Position+Vector3.new(0,dy,0))
                        local oldRoot=root.CFrame
                        root.CFrame=srvCF
                        cam.CFrame=CFrame.lookAt(srvCF.Position,target.Part.Position)
                        local r=table.pack(pcall(orig,self,action,...))
                        cam.CFrame=oldCam
                        root.CFrame=savedReal or oldRoot
                        if r[1]and r[2]~=false and config.BulletTracers then task.defer(spawn_tracer,srvCF.Position,target.Part.Position)end
                        if not r[1]then error(r[2],0)end
                        return table.unpack(r,2,r.n)
                    else
                        if savedReal and root then root.CFrame=savedReal end
                        cam.CFrame=CFrame.lookAt(oldCam.Position,target.Part.Position)
                        local r=table.pack(pcall(orig,self,action,...))
                        cam.CFrame=oldCam
                        if r[1]and r[2]~=false and config.BulletTracers then task.defer(spawn_tracer,oldCam.Position,target.Part.Position)end
                        if not r[1]then error(r[2],0)end
                        return table.unpack(r,2,r.n)
                    end
                end
            end
            if savedReal and root then root.CFrame=savedReal end
            local r=table.pack(pcall(orig,self,action,...))
            if r[1]and r[2]~=false and config.BulletTracers and cam then
                task.defer(spawn_tracer,cam.CFrame.Position,cam.CFrame.Position+cam.CFrame.LookVector*120)
            end
            if not r[1]then error(r[2],0)end
            return table.unpack(r,2,r.n)
        end
        return orig(self,action,...)
    end
end

local function install_silent_aim()
    if config.BulletManipulation and not state.OrigUtilRaycast then
        if not state.UtilMod then
            local mods=replicated:FindFirstChild("Modules")
            state.UtilMod=req_mod(mods and mods:FindFirstChild("Utility"))
        end
        if state.UtilMod and type(state.UtilMod.Raycast)=="function"then
            local orig=state.UtilMod.Raycast
            state.OrigUtilRaycast=orig
            state.UtilMod.Raycast=function(self,origin,targetPt,dist,filter,ftype,...)
                if state.Alive and config.BulletManipulation and os.clock()<=state.ShotWindow and typeof(origin)=="Vector3"and typeof(targetPt)=="Vector3"and(not dist or dist>=25)then
                    local lf=state.FighterCtrl and state.FighterCtrl.LocalFighter
                    if fighter_alive(lf)and is_holding_gun(lf)and(config.SilentAim or config.Ragebot)then
                        local target=(config.Ragebot and state.RageTarget)or(config.Ragebot and get_rage_target()or get_target(config.SilentAimFOV,config.WallCheck))
                        if target and target.Part and target.Humanoid and target.Humanoid.Health>0 then
                            local newOrigin=find_manip_origin(origin,target.Part.Position,target.Character)or origin
                            return orig(self,newOrigin,target.Part.Position,math.max(dist or 1000,1000),filter,ftype,...)
                        end
                    end
                end
                return orig(self,origin,targetPt,dist,filter,ftype,...)
            end
        end
    end
    if not state.FighterCtrl then
        local ps=local_player:FindFirstChild("PlayerScripts")
        local ctrls=ps and ps:FindFirstChild("Controllers")
        state.FighterCtrl=req_mod(ctrls and ctrls:FindFirstChild("FighterController"))
    end
    if state.FighterCtrl and state.FighterCtrl.LocalFighter then
        hook_fighter(state.FighterCtrl.LocalFighter)
    end
end

local overlay=Instance.new("ScreenGui")
overlay.Name="AxisRivalsOverlay"
overlay.ResetOnSpawn=false
overlay.IgnoreGuiInset=true
overlay.DisplayOrder=90
pcall(function()overlay.Parent=(gethui and gethui())or game:GetService("CoreGui")end)

local function make_circle(color)
    local f=Instance.new("Frame")
    f.BackgroundTransparency=1
    f.AnchorPoint=Vector2.new(.5,.5)
    f.Position=UDim2.fromScale(.5,.5)
    f.Visible=false
    f.Parent=overlay
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(1,0)
    c.Parent=f
    local s=Instance.new("UIStroke")
    s.Thickness=1.5
    s.Color=color
    s.Parent=f
    return f,s
end

local silentCircle,silentStroke=make_circle(config.SilentFOVColor)
local aimbotCircle,aimbotStroke=make_circle(config.AimbotFOVColor)

local crossH=Instance.new("Frame")
crossH.BorderSizePixel=0 crossH.AnchorPoint=Vector2.new(.5,.5) crossH.Position=UDim2.fromScale(.5,.5) crossH.Visible=false crossH.Parent=overlay
local crossV=Instance.new("Frame")
crossV.BorderSizePixel=0 crossV.AnchorPoint=Vector2.new(.5,.5) crossV.Position=UDim2.fromScale(.5,.5) crossV.Visible=false crossV.Parent=overlay

local hitLines={}
for i=1,4 do
    local f=Instance.new("Frame")
    f.BorderSizePixel=0 f.AnchorPoint=Vector2.new(.5,.5) f.Size=UDim2.fromOffset(10,2)
    f.Rotation=(i%2==1)and 45 or -45
    local sx,sy=(i<=2 and -1 or 1),((i==1 or i==4)and -1 or 1)
    f.Position=UDim2.new(.5,sx*7,.5,sy*7)
    f.Visible=false f.Parent=overlay
    hitLines[i]=f
end
local hitSound=Instance.new("Sound")
hitSound.SoundId="rbxassetid://160432334" hitSound.Volume=1 hitSound.Parent=overlay

local BONES={
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}

local function get_esp_entry(player)
    local entry=state.Esp[player]
    if entry then return entry end
    local box=Instance.new("Frame")
    box.BackgroundTransparency=1 box.BorderSizePixel=0 box.Visible=false box.Parent=overlay
    local stroke=Instance.new("UIStroke")
    stroke.Thickness=1.2 stroke.Parent=box
    local hpBg=Instance.new("Frame")
    hpBg.BorderSizePixel=0 hpBg.BackgroundColor3=Color3.new(0,0,0) hpBg.Visible=false hpBg.Parent=overlay
    local hpFill=Instance.new("Frame")
    hpFill.BorderSizePixel=0 hpFill.Parent=hpBg
    local nameLbl=Instance.new("TextLabel")
    nameLbl.BackgroundTransparency=1 nameLbl.Font=Enum.Font.GothamSemibold nameLbl.TextSize=12
    nameLbl.TextStrokeTransparency=.4 nameLbl.Visible=false nameLbl.Parent=overlay
    local distLbl=Instance.new("TextLabel")
    distLbl.BackgroundTransparency=1 distLbl.Font=Enum.Font.Gotham distLbl.TextSize=11
    distLbl.TextStrokeTransparency=.4 distLbl.Visible=false distLbl.Parent=overlay
    local wepLbl=Instance.new("TextLabel")
    wepLbl.BackgroundTransparency=1 wepLbl.Font=Enum.Font.Gotham wepLbl.TextSize=11
    wepLbl.TextStrokeTransparency=.4 wepLbl.Visible=false wepLbl.Parent=overlay
    local tracer=Instance.new("Frame")
    tracer.BorderSizePixel=0 tracer.AnchorPoint=Vector2.new(.5,.5) tracer.Visible=false tracer.Parent=overlay
    local skel={}
    for i=1,#BONES do
        local ln=Instance.new("Frame")
        ln.BorderSizePixel=0 ln.AnchorPoint=Vector2.new(.5,.5) ln.Visible=false ln.Parent=overlay
        skel[i]=ln
    end
    entry={Box=box,Stroke=stroke,HpBg=hpBg,HpFill=hpFill,Name=nameLbl,Dist=distLbl,Weapon=wepLbl,Tracer=tracer,Skel=skel}
    state.Esp[player]=entry
    return entry
end

local function hide_esp_entry(entry)
    entry.Box.Visible=false entry.HpBg.Visible=false entry.Name.Visible=false entry.Dist.Visible=false entry.Weapon.Visible=false entry.Tracer.Visible=false
    for _,ln in ipairs(entry.Skel)do ln.Visible=false end
end

local function render_visuals()
    if state.DesyncCF then
        local r=local_root()
        if r then r.CFrame=state.DesyncCF end
        state.DesyncCF=nil
    end
    local cam=workspace.CurrentCamera
    local myRoot=local_root()
    silentCircle.Visible=config.ShowSilentFOV and config.SilentAim
    if silentCircle.Visible then
        silentCircle.Size=UDim2.fromOffset(config.SilentAimFOV*2,config.SilentAimFOV*2)
        silentStroke.Color=config.SilentFOVColor
    end
    aimbotCircle.Visible=config.ShowAimbotFOV and config.Aimbot
    if aimbotCircle.Visible then
        aimbotCircle.Size=UDim2.fromOffset(config.AimbotFOV*2,config.AimbotFOV*2)
        aimbotStroke.Color=config.AimbotFOVColor
    end
    crossH.Visible=config.Crosshair crossV.Visible=config.Crosshair
    if config.Crosshair then
        crossH.BackgroundColor3=config.CrosshairColor crossV.BackgroundColor3=config.CrosshairColor
        crossH.Size=UDim2.fromOffset(config.CrosshairSize*2+config.CrosshairGap,2)
        crossV.Size=UDim2.fromOffset(2,config.CrosshairSize*2+config.CrosshairGap)
    end
    local showHit=config.Hitmarker and os.clock()<=state.HitUntil
    for i=1,4 do
        hitLines[i].Visible=showHit
        if showHit then hitLines[i].BackgroundColor3=config.HitmarkerColor end
    end
    local anyEsp=config.PlayerESP or config.SkeletonESP or config.PlayerNames or config.PlayerHealth or config.PlayerDistance or config.WeaponESP or config.PlayerTracers
    local anyVisual=anyEsp or config.PlayerChams or config.Hitmarker or config.HitSound
    if not anyVisual then
        if state.EspDirty then
            for _,entry in pairs(state.Esp)do hide_esp_entry(entry)end
            state.EspDirty=false
        end
        if state.ChamsDirty then
            for _,hl in pairs(state.Chams)do hl.Enabled=false end
            state.ChamsDirty=false
        end
        return
    end
    local seen={}
    for _,pl in ipairs(players:GetPlayers())do
        if pl~=local_player then
            seen[pl]=true
            local enemy=is_enemy(pl)
            local char=pl.Character
            local hum=char and char:FindFirstChildOfClass("Humanoid")
            local root=char and char:FindFirstChild("HumanoidRootPart")
            if enemy and hum then
                local prev=state.PrevHealths[pl]
                if prev and hum.Health<prev and os.clock()<=state.ShotWindow+.35 then
                    state.HitUntil=os.clock()+.16
                    if config.HitSound then pcall(function()hitSound:Play()end)end
                end
                state.PrevHealths[pl]=hum.Health
            else
                state.PrevHealths[pl]=nil
            end
            local show=(enemy or config.ShowTeammates)and cam and char and hum and hum.Health>0 and root
            local dist=show and myRoot and(root.Position-myRoot.Position).Magnitude or math.huge
            local inRange=show and dist<=config.ESPDistance
            local entry=state.Esp[pl]
            if anyEsp and inRange then
                local head=char:FindFirstChild("Head")
                local topPos=(head and head.Position or root.Position)+Vector3.new(0,1.2,0)
                local botPos=root.Position-Vector3.new(0,2.8,0)
                local top2,onTop=cam:WorldToViewportPoint(topPos)
                local bot2,onBot=cam:WorldToViewportPoint(botPos)
                if onTop or onBot then
                    entry=entry or get_esp_entry(pl)
                    state.EspDirty=true
                    local h=math.max(12,math.abs(bot2.Y-top2.Y))
                    local w=h*.58
                    local cx,cy=(top2.X+bot2.X)*.5,top2.Y
                    local boxCol=enemy and config.EnemyColor or config.TeamColor
                    entry.Box.Visible=config.PlayerESP
                    if config.PlayerESP then
                        entry.Box.Position=UDim2.fromOffset(cx-w*.5,cy)
                        entry.Box.Size=UDim2.fromOffset(w,h)
                        entry.Stroke.Color=boxCol
                    end
                    entry.HpBg.Visible=config.PlayerHealth
                    if config.PlayerHealth then
                        local ratio=math.clamp(hum.Health/math.max(hum.MaxHealth,1),0,1)
                        entry.HpBg.Position=UDim2.fromOffset(cx-w*.5-6,cy)
                        entry.HpBg.Size=UDim2.fromOffset(3,h)
                        entry.HpFill.BackgroundColor3=config.HealthColor
                        entry.HpFill.Position=UDim2.fromScale(0,1-ratio)
                        entry.HpFill.Size=UDim2.fromScale(1,ratio)
                    end
                    entry.Name.Visible=config.PlayerNames
                    if config.PlayerNames then
                        entry.Name.Text=pl.DisplayName or pl.Name
                        entry.Name.TextColor3=enemy and config.NameColor or config.TeamColor
                        entry.Name.Position=UDim2.fromOffset(cx-60,cy-15)
                        entry.Name.Size=UDim2.fromOffset(120,14)
                    end
                    entry.Dist.Visible=config.PlayerDistance
                    if config.PlayerDistance then
                        entry.Dist.Text=string.format("%dm",math.floor(dist+.5))
                        entry.Dist.TextColor3=config.DistanceColor
                        entry.Dist.Position=UDim2.fromOffset(cx-50,cy+h+2)
                        entry.Dist.Size=UDim2.fromOffset(100,12)
                    end
                    entry.Weapon.Visible=config.WeaponESP
                    if config.WeaponESP then
                        local f=state.FighterCtrl and state.FighterCtrl._player_to_fighter and state.FighterCtrl._player_to_fighter[pl]
                        local wname=f and f.EquippedItem and f.EquippedItem.Name or ""
                        entry.Weapon.Visible=wname~=""
                        if wname~=""then
                            entry.Weapon.Text=wname
                            entry.Weapon.TextColor3=config.WeaponColor
                            entry.Weapon.Position=UDim2.fromOffset(cx-60,cy+h+(config.PlayerDistance and 14 or 2))
                            entry.Weapon.Size=UDim2.fromOffset(120,12)
                        end
                    end
                    entry.Tracer.Visible=config.PlayerTracers
                    if config.PlayerTracers then
                        local vp=cam.ViewportSize
                        local from=Vector2.new(vp.X*.5,vp.Y)
                        local to=Vector2.new(cx,cy+h)
                        local diff=to-from
                        entry.Tracer.BackgroundColor3=enemy and config.TracerColor or config.TeamColor
                        entry.Tracer.Position=UDim2.fromOffset((from.X+to.X)*.5,(from.Y+to.Y)*.5)
                        entry.Tracer.Size=UDim2.fromOffset(diff.Magnitude,1.2)
                        entry.Tracer.Rotation=math.deg(math.atan2(diff.Y,diff.X))
                    end
                    for i,pair in ipairs(BONES)do
                        local ln=entry.Skel[i]
                        if config.SkeletonESP then
                            local p1,p2=char:FindFirstChild(pair[1]),char:FindFirstChild(pair[2])
                            if p1 and p2 then
                                local s1,on1=cam:WorldToViewportPoint(p1.Position)
                                local s2,on2=cam:WorldToViewportPoint(p2.Position)
                                if on1 and on2 then
                                    local v1,v2=Vector2.new(s1.X,s1.Y),Vector2.new(s2.X,s2.Y)
                                    local d=v2-v1
                                    ln.BackgroundColor3=enemy and config.SkeletonColor or config.TeamColor
                                    ln.Position=UDim2.fromOffset((v1.X+v2.X)*.5,(v1.Y+v2.Y)*.5)
                                    ln.Size=UDim2.fromOffset(d.Magnitude,1.2)
                                    ln.Rotation=math.deg(math.atan2(d.Y,d.X))
                                    ln.Visible=true
                                else
                                    ln.Visible=false
                                end
                            else
                                ln.Visible=false
                            end
                        else
                            ln.Visible=false
                        end
                    end
                elseif entry then
                    hide_esp_entry(entry)
                end
            elseif entry then
                hide_esp_entry(entry)
            end
            local hl=state.Chams[pl]
            if config.PlayerChams and inRange then
                if not hl or hl.Parent~=char then
                    if hl then hl:Destroy()end
                    hl=Instance.new("Highlight")
                    hl.Name="AxisRivalsCham"
                    hl.Parent=char
                    state.Chams[pl]=hl
                end
                state.ChamsDirty=true
                local c=enemy and config.ChamsColor or config.TeamColor
                hl.FillColor=c hl.OutlineColor=c hl.FillTransparency=.55 hl.OutlineTransparency=.15
                hl.DepthMode=config.ChamsVisibleOnly and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
                hl.Enabled=true
            elseif hl then
                hl.Enabled=false
            end
        end
    end
    for pl,entry in pairs(state.Esp)do
        if not seen[pl]then
            entry.Box:Destroy() entry.HpBg:Destroy() entry.Name:Destroy() entry.Dist:Destroy() entry.Weapon:Destroy() entry.Tracer:Destroy()
            for _,ln in ipairs(entry.Skel)do ln:Destroy()end
            state.Esp[pl]=nil
        end
    end
    for pl,hl in pairs(state.Chams)do
        if not seen[pl]then hl:Destroy() state.Chams[pl]=nil end
    end
end

local function restore_vm_chams()
    for part,orig in pairs(state.VMOrig)do
        if part and part.Parent then
            pcall(function()part.Material=orig.Material part.Color=orig.Color part.Transparency=orig.Transparency end)
        end
        state.VMOrig[part]=nil
    end
end

local function apply_vm_chams()
    if not(config.GunChams or config.HandChams)then
        if next(state.VMOrig)then restore_vm_chams()end
        return
    end
    local vms=workspace:FindFirstChild("ViewModels")
    if not vms then return end
    local gunMat=Enum.Material[config.GunChamsMaterial]or Enum.Material.ForceField
    local handMat=Enum.Material[config.HandChamsMaterial]or Enum.Material.ForceField
    for _,vm in ipairs(vms:GetChildren())do
        for _,d in ipairs(vm:GetDescendants())do
            if d:IsA("BasePart")and d.Transparency<1 then
                local low=d.Name:lower()
                local isHand=low:find("arm")or low:find("hand")or low:find("sleeve")or low:find("glove")
                local use=isHand and config.HandChams or(not isHand and config.GunChams)
                if use then
                    if not state.VMOrig[d]then state.VMOrig[d]={Material=d.Material,Color=d.Color,Transparency=d.Transparency}end
                    d.Material=isHand and handMat or gunMat
                    d.Color=isHand and config.HandChamsColor or config.GunChamsColor
                elseif state.VMOrig[d]then
                    local o=state.VMOrig[d]
                    d.Material=o.Material d.Color=o.Color d.Transparency=o.Transparency
                    state.VMOrig[d]=nil
                end
            end
        end
    end
end

local SKY_PRESETS={
    Night={Bk="rbxassetid://12064107",Dn="rbxassetid://12064152",Ft="rbxassetid://12064121",Lf="rbxassetid://12063984",Rt="rbxassetid://12064115",Up="rbxassetid://12064131",StarCount=3000},
    ["Purple Nebula"]={Bk="rbxassetid://159454299",Dn="rbxassetid://159454296",Ft="rbxassetid://159454293",Lf="rbxassetid://159454286",Rt="rbxassetid://159454300",Up="rbxassetid://159454288",StarCount=2500},
    Sunset={Bk="rbxassetid://458016711",Dn="rbxassetid://458016826",Ft="rbxassetid://458016532",Lf="rbxassetid://458016655",Rt="rbxassetid://458016782",Up="rbxassetid://458016792",StarCount=500},
    Galaxy={Bk="rbxassetid://149397692",Dn="rbxassetid://149397686",Ft="rbxassetid://149397697",Lf="rbxassetid://149397684",Rt="rbxassetid://149397688",Up="rbxassetid://149397702",StarCount=4000},
    Void={Bk="rbxassetid://0",Dn="rbxassetid://0",Ft="rbxassetid://0",Lf="rbxassetid://0",Rt="rbxassetid://0",Up="rbxassetid://0",StarCount=0},
    Clear={Bk="",Dn="",Ft="",Lf="",Rt="",Up="",StarCount=1500},
}

local function apply_sky()
    if not state.OrigSky then
        local existing=lighting:FindFirstChildOfClass("Sky")
        if existing then state.OrigSky=existing end
    end
    if state.CustomSkyObj then state.CustomSkyObj:Destroy() state.CustomSkyObj=nil end
    if config.CustomSky then
        if not state.WorldGuard then
            state.WorldGuard=true
            connect(lighting.ChildAdded,function(child)
                if state.Alive and config.CustomSky and child:IsA("Sky")and child.Name~="AxisRivalsSky"then
                    task.defer(apply_sky)
                end
            end)
        end
        if state.OrigSky and state.OrigSky.Parent==lighting then state.OrigSky.Parent=nil end
        local p=SKY_PRESETS[config.SkyPreset]or SKY_PRESETS.Night
        local sky=Instance.new("Sky")
        sky.Name="AxisRivalsSky"
        sky.SkyboxBk=p.Bk sky.SkyboxDn=p.Dn sky.SkyboxFt=p.Ft
        sky.SkyboxLf=p.Lf sky.SkyboxRt=p.Rt sky.SkyboxUp=p.Up
        sky.StarCount=p.StarCount
        sky.Parent=lighting
        state.CustomSkyObj=sky
    elseif state.OrigSky then
        state.OrigSky.Parent=lighting
    end
end

local function apply_rain()
    if not config.Rain then
        if state.RainPart then state.RainPart:Destroy() state.RainPart=nil state.RainEmitter=nil end
        return
    end
    if not state.RainPart or not state.RainPart.Parent then
        local p=Instance.new("Part")
        p.Name="AxisRivalsRain" p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false
        p.Transparency=1 p.Size=Vector3.new(90,1,90) p.Parent=workspace
        local em=Instance.new("ParticleEmitter")
        em.Texture="rbxassetid://241685484"
        em.Lifetime=NumberRange.new(.6,.9)
        em.Speed=NumberRange.new(55,75)
        em.EmissionDirection=Enum.NormalId.Bottom
        em.Size=NumberSequence.new(.22)
        em.Transparency=NumberSequence.new(.25)
        em.Parent=p
        state.RainPart=p state.RainEmitter=em
    end
    if state.RainEmitter then
        state.RainEmitter.Color=ColorSequence.new(config.RainColor)
        state.RainEmitter.Rate=config.RainIntensity*90
    end
end

local function apply_world_visuals()
    if not state.LightOrig then
        state.LightOrig={Brightness=lighting.Brightness,Ambient=lighting.Ambient,OutdoorAmbient=lighting.OutdoorAmbient,FogColor=lighting.FogColor,FogEnd=lighting.FogEnd,FogStart=lighting.FogStart,ClockTime=lighting.ClockTime,GlobalShadows=lighting.GlobalShadows}
    end
    if config.Fullbright then
        lighting.Brightness=2 lighting.Ambient=Color3.new(1,1,1) lighting.OutdoorAmbient=Color3.new(1,1,1)
    elseif config.WorldTint then
        lighting.Brightness=state.LightOrig.Brightness lighting.Ambient=config.WorldTintColor lighting.OutdoorAmbient=config.WorldTintColor
    else
        lighting.Brightness=state.LightOrig.Brightness lighting.Ambient=state.LightOrig.Ambient lighting.OutdoorAmbient=state.LightOrig.OutdoorAmbient
    end
    lighting.GlobalShadows=not(config.Fullbright or config.NoShadows)and state.LightOrig.GlobalShadows or false
    if config.NoFog then
        lighting.FogEnd=1e5 lighting.FogStart=1e5 lighting.FogColor=state.LightOrig.FogColor
    elseif config.CustomFog then
        lighting.FogColor=config.FogColor lighting.FogStart=config.FogStart lighting.FogEnd=math.max(config.FogEnd,config.FogStart+10)
    else
        lighting.FogColor=state.LightOrig.FogColor lighting.FogEnd=state.LightOrig.FogEnd lighting.FogStart=state.LightOrig.FogStart
    end
    if config.CustomTime then
        lighting.ClockTime=config.TimeOfDay
    else
        lighting.ClockTime=state.LightOrig.ClockTime
    end
end

local function sync_fov_bind()
    if config.CameraFOV and not state.FOVBound then
        state.FOVBound=true
        run_service:BindToRenderStep("AxisRivalsFOV",Enum.RenderPriority.Camera.Value+2,function()
            if not state.Alive or not config.CameraFOV then return end
            local cam=workspace.CurrentCamera
            if cam then
                state.OriginalFOV=state.OriginalFOV or cam.FieldOfView
                cam.FieldOfView=config.CameraFOVValue
            end
        end)
    elseif not config.CameraFOV and state.FOVBound then
        state.FOVBound=false
        pcall(function()run_service:UnbindFromRenderStep("AxisRivalsFOV")end)
        if state.OriginalFOV and workspace.CurrentCamera then
            workspace.CurrentCamera.FieldOfView=state.OriginalFOV
            state.OriginalFOV=nil
        end
    end
end

local function apply_third_person()
    if not state.CameraCtrl then
        local ps=local_player:FindFirstChild("PlayerScripts")
        local ctrls=ps and ps:FindFirstChild("Controllers")
        state.CameraCtrl=req_mod(ctrls and ctrls:FindFirstChild("CameraController"))
    end
    local cc=state.CameraCtrl
    if cc then
        if type(cc.SetThirdPersonOverride)=="function"then
            pcall(cc.SetThirdPersonOverride,cc,config.ThirdPerson and true or nil)
        end
        local cs=cc.CameraState
        if cs and cs.States and type(cs._SetPOVState)=="function"then
            pcall(cs._SetPOVState,cs,config.ThirdPerson and cs.States.ThirdPerson or cs.States.FirstPerson)
        end
    end
    if config.ThirdPerson then
        if not state.OrigCamZoom then state.OrigCamZoom={Max=local_player.CameraMaxZoomDistance,Min=local_player.CameraMinZoomDistance,Mode=local_player.CameraMode}end
        local_player.CameraMode=Enum.CameraMode.Classic
        local_player.CameraMinZoomDistance=6
        local_player.CameraMaxZoomDistance=12
    elseif state.OrigCamZoom then
        local_player.CameraMode=state.OrigCamZoom.Mode
        local_player.CameraMinZoomDistance=state.OrigCamZoom.Min
        local_player.CameraMaxZoomDistance=state.OrigCamZoom.Max
        state.OrigCamZoom=nil
    end
end

local function update_server_vis(cf)
    if not config.ServerVisualizer or not cf then
        if state.ServerVis then state.ServerVis:Destroy() state.ServerVis=nil state.ServerVisBox=nil end
        return
    end
    if not state.ServerVis or not state.ServerVis.Parent then
        local p=Instance.new("Part")
        p.Name="AxisRivalsServerVis" p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false
        p.Material=Enum.Material.ForceField p.Transparency=.55 p.Size=Vector3.new(2.2,4.8,1.4) p.Parent=workspace
        local sb=Instance.new("SelectionBox")
        sb.LineThickness=.04 sb.Adornee=p sb.Parent=p
        state.ServerVis=p state.ServerVisBox=sb
    end
    state.ServerVis.Color=config.ServerVisColor
    state.ServerVisBox.Color3=config.ServerVisColor
    state.ServerVis.CFrame=cf
end

local function step_movement(dt)
    if (config.GunChams or config.HandChams)and os.clock()-state.LastVM>.15 then
        state.LastVM=os.clock()
        pcall(apply_vm_chams)
    end
    if config.Rain and state.RainPart and os.clock()-state.LastRain>.1 then
        state.LastRain=os.clock()
        local cam=workspace.CurrentCamera
        if cam then state.RainPart.CFrame=CFrame.new(cam.CFrame.Position+Vector3.new(0,22,0))end
    end
    local anyWorld=config.CustomSky or config.Fullbright or config.NoShadows or config.WorldTint or config.CustomFog or config.NoFog or config.CustomTime
    if (anyWorld or config.ThirdPerson)and os.clock()-state.LastWorld>.5 then
        state.LastWorld=os.clock()
        if anyWorld then
            pcall(apply_world_visuals)
            if config.CustomSky and(not state.CustomSkyObj or state.CustomSkyObj.Parent~=lighting)then pcall(apply_sky)end
        end
        if config.ThirdPerson then pcall(apply_third_person)end
    end
    if not(config.SpeedBoost or config.BunnyHop or config.JumpBoost or config.NoClip or config.Fly or config.AntiAim or config.FakeLag or config.Desync or config.MagicBullet)
        and not state.OriginalWalkSpeed and not state.FlyBV and state.OriginalAutoRotate==nil and state.ChokeTick==0 and not state.ServerVis then
        return
    end
    local char=local_char()
    local root=local_root()
    local hum=local_hum()
    if not char or not root or not hum then return end
    if config.SpeedBoost then
        state.OriginalWalkSpeed=state.OriginalWalkSpeed or hum.WalkSpeed
        local base=16*config.SpeedMultiplier
        if hum.MoveDirection.Magnitude>.05 then
            root.AssemblyLinearVelocity=Vector3.new(hum.MoveDirection.X*base,root.AssemblyLinearVelocity.Y,hum.MoveDirection.Z*base)
        end
    elseif state.OriginalWalkSpeed then
        hum.WalkSpeed=state.OriginalWalkSpeed
        state.OriginalWalkSpeed=nil
    end
    if config.BunnyHop and hum.MoveDirection.Magnitude>.05 and hum.FloorMaterial~=Enum.Material.Air then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
    if state.JumpHum~=hum then
        state.JumpHum=hum
        if state.JumpConn then state.JumpConn:Disconnect()end
        state.JumpConn=connect(hum.StateChanged,function(_,new)
            if new==Enum.HumanoidStateType.Jumping and config.JumpBoost and state.Alive then
                local r=hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
                if r then r.AssemblyLinearVelocity+=Vector3.new(0,config.JumpPower,0)end
            end
        end)
    end
    if config.NoClip then
        for _,p in ipairs(char:GetDescendants())do
            if p:IsA("BasePart")and p.CanCollide then p.CanCollide=false end
        end
    end
    if config.Fly then
        if not state.FlyBV or state.FlyBV.Parent~=root then
            local bv=Instance.new("BodyVelocity")
            bv.MaxForce=Vector3.new(1e5,1e5,1e5) bv.Velocity=Vector3.zero bv.Parent=root
            state.FlyBV=bv
        end
        local cam=workspace.CurrentCamera
        local dir=Vector3.zero
        if cam then
            if input_service:IsKeyDown(Enum.KeyCode.W)then dir+=cam.CFrame.LookVector end
            if input_service:IsKeyDown(Enum.KeyCode.S)then dir-=cam.CFrame.LookVector end
            if input_service:IsKeyDown(Enum.KeyCode.D)then dir+=cam.CFrame.RightVector end
            if input_service:IsKeyDown(Enum.KeyCode.A)then dir-=cam.CFrame.RightVector end
            if input_service:IsKeyDown(Enum.KeyCode.Space)then dir+=Vector3.yAxis end
            if input_service:IsKeyDown(Enum.KeyCode.LeftControl)then dir-=Vector3.yAxis end
        end
        state.FlyBV.Velocity=dir.Magnitude>0 and dir.Unit*config.FlySpeed or Vector3.zero
    elseif state.FlyBV then
        state.FlyBV:Destroy() state.FlyBV=nil
    end
    if config.AntiAim and not config.Fly then
        state.OriginalAutoRotate=state.OriginalAutoRotate==nil and hum.AutoRotate or state.OriginalAutoRotate
        hum.AutoRotate=false
        local yaw=0
        if config.AntiAimMode=="Spin"then
            state.SpinYaw=(state.SpinYaw+config.SpinSpeed*dt*6)%360
            yaw=math.rad(state.SpinYaw)
        elseif config.AntiAimMode=="Jitter"then
            state.JitterFlip=-state.JitterFlip
            local cam=workspace.CurrentCamera
            local base=cam and math.atan2(-cam.CFrame.LookVector.X,-cam.CFrame.LookVector.Z)or 0
            yaw=base+math.rad(180+state.JitterFlip*config.JitterAngle)
        else
            local cam=workspace.CurrentCamera
            local base=cam and math.atan2(-cam.CFrame.LookVector.X,-cam.CFrame.LookVector.Z)or 0
            yaw=base+math.rad(180)
        end
        root.CFrame=CFrame.new(root.Position)*CFrame.Angles(0,yaw,0)
    elseif state.OriginalAutoRotate~=nil then
        hum.AutoRotate=state.OriginalAutoRotate state.OriginalAutoRotate=nil
    end
    if config.FakeLag then
        state.ChokeTick=(state.ChokeTick+1)%(math.max(config.FakeLagChoke,1)+1)
        pcall(function()network_client:SetOutgoingKBPSLimit(state.ChokeTick==0 and 0 or 1)end)
    elseif state.ChokeTick~=0 then
        state.ChokeTick=0
        pcall(function()network_client:SetOutgoingKBPSLimit(0)end)
    end
    local srvCF=nil
    if config.MagicBullet and not config.Fly and hum.Health>0 then
        local target=state.RageTarget or get_rage_target()
        if target and target.Part then
            local dy=config.TeleportMode=="Below"and -config.TeleportOffset or config.TeleportOffset
            state.DesyncCF=root.CFrame
            srvCF=CFrame.new(target.Part.Position+Vector3.new(0,dy,0))
            root.CFrame=srvCF
        end
    elseif config.Desync and not config.Fly and hum.Health>0 then
        state.DesyncCF=root.CFrame
        srvCF=state.DesyncCF*CFrame.new(0,-config.DesyncDepth,0)
        root.CFrame=srvCF
    end
    update_server_vis(srvCF)
end

local RECOIL_KEYS={ShootRecoil=0,ShootCameraDisplacementRecoil=Vector2.zero,ShootCameraDisplacementRecoilWhileAiming=Vector2.zero}
local SPREAD_KEYS={ShootSpread=0,QuickShotSpread=0,ShootSpreadPerVelocityUnit=0,ShootSpreadPerVelocityLimit=0}
local RAPID_KEYS={ShootCooldown=.03,BurstCooldown=.02,QuickShotCooldown=.03,AttackCooldown=.05}

local function apply_gun_mods()
    if not state.ItemLib then
        local mods=replicated:FindFirstChild("Modules")
        state.ItemLib=req_mod(mods and mods:FindFirstChild("ItemLibrary"))
    end
    local items=state.ItemLib and state.ItemLib.Items
    if not items then return end
    for _,info in pairs(items)do
        if type(info)=="table"and(info.Type=="Gun"or info.Type=="Melee")then
            local orig=state.GunOrig[info]or{}
            state.GunOrig[info]=orig
            for keys,on in pairs({[RECOIL_KEYS]=config.NoRecoil,[SPREAD_KEYS]=config.NoSpread,[RAPID_KEYS]=config.RapidFire})do
                for k,v in pairs(keys)do
                    if info[k]~=nil or orig[k]~=nil then
                        if on then
                            if orig[k]==nil then orig[k]=info[k]end
                            info[k]=v
                        elseif orig[k]~=nil then
                            info[k]=orig[k]
                            orig[k]=nil
                        end
                    end
                end
            end
        end
    end
end

local function step_duel()
    if not(config.AutoRematch or config.AutoPlayAgain)then return end
    if not state.DuelCtrl then
        local ps=local_player:FindFirstChild("PlayerScripts")
        local ctrls=ps and ps:FindFirstChild("Controllers")
        state.DuelCtrl=req_mod(ctrls and ctrls:FindFirstChild("DuelController"))
    end
    local d=state.DuelCtrl and state.DuelCtrl.CurrentObject
    if not d or state.HandledDuels[d]then return end
    local ok,avail=pcall(d.Get,d,"RematchAvailable")
    if not ok or avail==nil then return end
    state.HandledDuels[d]=true
    local rems=replicated:FindFirstChild("Remotes")
    if config.AutoRematch and rems and rems:FindFirstChild("Duels")and rems.Duels:FindFirstChild("Rematch")then
        pcall(function()rems.Duels.Rematch:FireServer()end)
    end
    if config.AutoPlayAgain and rems and rems:FindFirstChild("Matchmaking")and rems.Matchmaking:FindFirstChild("PlayAgain")then
        task.delay(config.AutoRematch and 8 or 2,function()
            if state.Alive and config.AutoPlayAgain and state.DuelCtrl and state.DuelCtrl.CurrentObject==d then
                pcall(function()rems.Matchmaking.PlayAgain:FireServer()end)
            end
        end)
    end
end

local function step_combat()
    if not(config.SilentAim or config.Ragebot or config.Aimbot or config.Triggerbot or config.MeleeAura or config.KnifeRage or config.RapidFire or config.NoRecoil or config.AutoRematch or config.AutoPlayAgain)then
        return
    end
    local cam=workspace.CurrentCamera
    local now=os.clock()
    if now-state.LastSlow>.5 then
        state.LastSlow=now
        if config.SilentAim or config.Ragebot or config.RapidFire then
            if not state.FighterCtrl then
                local ps=local_player:FindFirstChild("PlayerScripts")
                local ctrls=ps and ps:FindFirstChild("Controllers")
                state.FighterCtrl=req_mod(ctrls and ctrls:FindFirstChild("FighterController"))
            end
            if state.FighterCtrl and state.FighterCtrl.LocalFighter then
                hook_fighter(state.FighterCtrl.LocalFighter)
            end
        end
        pcall(step_duel)
    end
    if config.NoRecoil then
        if not state.CameraCtrl then
            local ps=local_player:FindFirstChild("PlayerScripts")
            local ctrls=ps and ps:FindFirstChild("Controllers")
            state.CameraCtrl=req_mod(ctrls and ctrls:FindFirstChild("CameraController"))
        end
        if state.CameraCtrl and state.CameraCtrl.ShakeCFrame~=nil then
            state.CameraCtrl.ShakeCFrame=CFrame.identity
        end
    end
    if config.RapidFire then
        local fighter=state.FighterCtrl and state.FighterCtrl.LocalFighter
        if fighter and fighter.Items then
            for _,item in pairs(fighter.Items)do
                item._shoot_cooldown=0
                item._attack_cooldown=0
                item._is_revolver_quick_shooting=0
                item._shoot_cooldown_no_ammo=0
                if item.Cooldowns and item.Cooldowns.Cooldowns then
                    for i=#item.Cooldowns.Cooldowns,1,-1 do
                        local cd=item.Cooldowns.Cooldowns[i]
                        if cd and cd.Name then item.Cooldowns:Clear(cd.Name)end
                    end
                end
            end
        end
    end
    if config.Ragebot and not state.RageFiring and os.clock()>=state.RageAt then
        local lf=state.FighterCtrl and state.FighterCtrl.LocalFighter
        if fighter_alive(lf)and is_holding_gun(lf)then
            local item=lf.EquippedItem
            local tNow=tick()
            local busy=(not config.RapidFire and item._shoot_cooldown and tNow<item._shoot_cooldown)
                or(item._reload_cooldown and tNow<item._reload_cooldown)
            if not busy and type(item.IsEquipping)=="function"then
                local okE,eq=pcall(item.IsEquipping,item)
                if okE and eq then busy=true end
            end
            if not busy and type(item.Get)=="function"then
                local okA,ammo=pcall(item.Get,item,"Ammo")
                if okA and type(ammo)=="number"and ammo<=0 then busy=true end
            end
            if not busy then
                local target=get_rage_target()
                if target and target.Part then
                    state.RageFiring=true
                    state.RageAt=os.clock()+math.max(config.RageFireDelay,50)/1000
                    task.spawn(function()
                        pcall(lf.Input,lf,"StartShooting")
                        task.wait(.03)
                        if state.Alive then pcall(lf.Input,lf,"FinishShooting")end
                        state.RageFiring=false
                    end)
                end
            end
        else
            state.RageTarget=nil
        end
    elseif not config.MagicBullet then
        state.RageTarget=nil
    end
    if config.Aimbot and cam then
        local holding=config.AimbotAlways or input_service:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)or input_service:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        if holding then
            local target=get_target(config.AimbotFOV,config.WallCheck)
            if target and target.Part then
                local pos=target.Part.Position
                if config.AimbotPrediction then
                    local dist=(pos-cam.CFrame.Position).Magnitude
                    pos+=target.Part.AssemblyLinearVelocity*(dist/300)
                end
                local desired=CFrame.lookAt(cam.CFrame.Position,pos)
                cam.CFrame=cam.CFrame:Lerp(desired,math.clamp(1/math.max(config.AimbotSmooth,1),.05,1))
            end
        end
    end
    if config.Triggerbot and cam and os.clock()>=state.TriggerAt then
        local char=local_char()
        ray_params.FilterDescendantsInstances=char and{cam,char}or{cam}
        local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*1000,ray_params)
        if hit and hit.Instance then
            local model=hit.Instance:FindFirstAncestorOfClass("Model")
            local pl=model and players:GetPlayerFromCharacter(model)
            if pl and is_enemy(pl)then
                local lf=state.FighterCtrl and state.FighterCtrl.LocalFighter
                if lf then
                    state.TriggerAt=os.clock()+math.max(config.TriggerbotDelay,20)/1000
                    pcall(lf.Input,lf,"StartShooting")
                end
            end
        end
    end
    if (config.MeleeAura or config.KnifeRage) and os.clock()>=state.MeleeAt then
        local root=local_root()
        if root then
            for _,pl in ipairs(players:GetPlayers())do
                if is_enemy(pl)and pl.Character then
                    local eroot=pl.Character:FindFirstChild("HumanoidRootPart")
                    local ehum=pl.Character:FindFirstChildOfClass("Humanoid")
                    if eroot and ehum and ehum.Health>0 and(eroot.Position-root.Position).Magnitude<=config.MeleeRange then
                        state.MeleeAt=os.clock()+(config.KnifeRage and .08 or .25)
                        if config.KnifeRage and cam then
                            cam.CFrame=CFrame.lookAt(cam.CFrame.Position,eroot.Position)
                        end
                        if mouse1press and mouse1release then
                            task.spawn(function()mouse1press()task.wait(.02)mouse1release()end)
                        end
                        break
                    end
                end
            end
        end
    end
end

local function install_antiflash()
    if state.AntiFlashInstalled then return end
    state.AntiFlashInstalled=true
    local function check_fb(child)
        if config.AntiFlash and child and child.Name=="Flashbang"then pcall(child.Destroy,child)end
    end
    connect(lighting.ChildAdded,check_fb)
    if workspace.CurrentCamera then connect(workspace.CurrentCamera.ChildAdded,check_fb)end
    check_fb(lighting:FindFirstChild("Flashbang"))
    if workspace.CurrentCamera then check_fb(workspace.CurrentCamera:FindFirstChild("Flashbang"))end
end

local function cos_type(name)
    local cl=state.CosLib
    local c=cl and type(name)=="string"and cl.Cosmetics and cl.Cosmetics[name]
    local t=c and cl.Types and cl.Types[c.Type]
    return t and(t.IsWeaponCosmetic or c.Type=="Emote")and c.Type or nil
end

local function replicate_data(key)
    local pdc=state.PDC
    if pdc and pdc.CurrentData and type(pdc.CurrentData.Replicate)=="function"then
        state.ApplyingCos=true
        pcall(pdc.CurrentData.Replicate,pdc.CurrentData,key)
        state.ApplyingCos=false
    end
end

local function apply_local_cosmetics()
    local pdc=state.PDC
    if state.ApplyingCos or not config.UnlockCosmetics or not pdc or not pdc.CurrentData then return end
    local changed=false
    for _,wd in pairs(pdc:Get("WeaponInventory")or{})do
        for ty,want in pairs(state.Skins[wd.Name]or{})do
            if not wd[ty]or wd[ty].Name~=want then
                local key=wd.Name.."|"..ty
                if state.RealSkins[key]==nil then state.RealSkins[key]=wd[ty]or false end
                local entry=wd[ty]and table.clone(wd[ty])or{}
                entry.Name=want
                wd[ty]=entry
                changed=true
            end
        end
    end
    if changed then replicate_data("WeaponInventory")end
end

local function restore_local_cosmetics()
    local pdc=state.PDC
    if not pdc or not pdc.CurrentData then return end
    local winv=pdc:Get("WeaponInventory")or{}
    for key in pairs(state.RealSkins)do
        local w,ty=key:match("^(.-)|(.+)$")
        if w then
            for _,wd in pairs(winv)do
                if wd.Name==w then wd[ty]=state.RealSkins[key]or nil break end
            end
        end
        state.RealSkins[key]=nil
    end
    replicate_data("WeaponInventory")
end

local function apply_local_emotes()
    local pdc=state.PDC
    if state.ApplyingCos or not config.UnlockCosmetics or not pdc or not pdc.CurrentData then return end
    local eq=pdc:Get("EquippedEmotes")
    if type(eq)~="table"then return end
    local changed=false
    for slot,name in pairs(state.Emotes)do
        if not eq[slot]or eq[slot].Name~=name then
            if state.RealEmotes[slot]==nil then state.RealEmotes[slot]=eq[slot]or false end
            eq[slot]={Name=name}
            changed=true
        end
    end
    if changed then replicate_data("EquippedEmotes")end
end

local function restore_local_emotes()
    local pdc=state.PDC
    local eq=pdc and pdc.CurrentData and pdc:Get("EquippedEmotes")
    if eq then
        for slot in pairs(state.RealEmotes)do
            eq[slot]=state.RealEmotes[slot]or nil
            state.RealEmotes[slot]=nil
        end
        replicate_data("EquippedEmotes")
    end
end

local COS_FILE="axis_rivals_cosmetics.json"

local function save_cosmetics()
    if not writefile then return end
    pcall(function()
        writefile(COS_FILE,http_service:JSONEncode({Skins=state.Skins,Emotes=state.Emotes}))
    end)
end

local function load_cosmetics()
    if not(isfile and readfile and isfile(COS_FILE))then return end
    local ok,data=pcall(function()return http_service:JSONDecode(readfile(COS_FILE))end)
    if ok and type(data)=="table"then
        if type(data.Skins)=="table"then state.Skins=data.Skins end
        if type(data.Emotes)=="table"then state.Emotes=data.Emotes end
    end
end
load_cosmetics()

local function on_select_cosmetic(name)
    if not config.UnlockCosmetics or not state.EqMod or not state.CosLib or not state.PDC then return end
    local ty,w=state.EqMod:GetCustomizingType(),state.EqMod:GetSelectedWeapon()
    if not w or not ty or not state.CosLib.Types[ty]or not state.CosLib.Types[ty].IsWeaponCosmetic then return end
    local owned=name=="NONE_COSMETIC"or cos_type(name)~=ty or state.OrigOwns(state.CosLib,state.PDC:Get("CosmeticInventory"),name,w)
    state.Skins[w]=state.Skins[w]or{}
    if owned then
        state.Skins[w][ty]=nil
        local key=w.."|"..ty
        if state.RealSkins[key]~=nil then
            for _,wd in pairs(state.PDC:Get("WeaponInventory")or{})do
                if wd.Name==w then wd[ty]=state.RealSkins[key]or nil break end
            end
            state.RealSkins[key]=nil
            replicate_data("WeaponInventory")
        end
    else
        state.Skins[w][ty]=name
        apply_local_cosmetics()
    end
    save_cosmetics()
end

local function unlock_cosmetics(enabled)
    pcall(function()
        if not state.CosLib then
            local mods=replicated:FindFirstChild("Modules")
            local ps=local_player:FindFirstChild("PlayerScripts")
            local ctrls=ps and ps:FindFirstChild("Controllers")
            local uiMods=ps and ps:FindFirstChild("Modules")
            local crc=uiMods and uiMods:FindFirstChild("ClientReplicatedClasses")
            local cf=crc and crc:FindFirstChild("ClientFighter")
            local ci=cf and cf:FindFirstChild("ClientItem")
            state.CosLib=req_mod(mods and mods:FindFirstChild("CosmeticLibrary"))
            state.ItemLib=state.ItemLib or req_mod(mods and mods:FindFirstChild("ItemLibrary"))
            state.PDC=req_mod(ctrls and ctrls:FindFirstChild("PlayerDataController"))
            state.ECMod=req_mod(ctrls and ctrls:FindFirstChild("EmoteController"))
            state.EqMod=req_mod(uiMods and uiMods:FindFirstChild("UserInterface")and uiMods.UserInterface:FindFirstChild("Equipment"))
            state.VMMod=req_mod(ci and ci:FindFirstChild("ClientViewModel"))
        end
        local cl,pdc,eq,vm,ec=state.CosLib,state.PDC,state.EqMod,state.VMMod,state.ECMod
        if cl and not state.CosmeticsDone then
            state.CosmeticsDone=true
            state.OrigOwns=cl.OwnsCosmetic
            state.OrigOwnsAny=cl.OwnsCosmeticForSomething
            cl.OwnsCosmetic=function(self,inv,name,w,...)
                if state.Alive and config.UnlockCosmetics and cos_type(name)then return true end
                return state.OrigOwns(self,inv,name,w,...)
            end
            cl.OwnsCosmeticForSomething=function(self,inv,name,...)
                if state.Alive and config.UnlockCosmetics and cos_type(name)then return true end
                return state.OrigOwnsAny(self,inv,name,...)
            end
            if eq then
                local mt=getmetatable(eq)
                local origSel=mt and mt.__index and mt.__index.SelectCosmetic
                if type(origSel)=="function"then
                    state.OrigSelectCos=origSel
                    eq.SelectCosmetic=function(self,...)
                        local r=table.pack(origSel(self,...))
                        if state.Alive then pcall(on_select_cosmetic,(...))end
                        return table.unpack(r,1,r.n)
                    end
                end
            end
            if vm and type(vm.Get)=="function"then
                state.OrigVMGet=vm.Get
                vm.Get=function(self,key)
                    local v=self.Data[key]
                    if(key=="Name"or key=="Wrap"or key=="Charm")and config.UnlockCosmetics and state.Alive then
                        local item=rawget(self,"ClientItem")
                        local f=item and item.ClientFighter
                        local p=f and f.IsLocalPlayer and type(item.Name)=="string"and state.Skins[item.Name]
                        if p then
                            if key=="Name"then
                                local c=p.Skin and cl.Cosmetics[p.Skin]
                                return c and c.ItemName==item.Name and state.ItemLib and state.ItemLib.ViewModels[p.Skin]and p.Skin or v
                            end
                            local want=p[key]
                            if want then
                                local new=type(v)=="table"and table.clone(v)or{}
                                new.Name=want
                                return new
                            end
                        end
                    end
                    return v
                end
            end
            if ec then
                local mt=getmetatable(ec)
                local idx=mt and mt.__index
                local origEq=idx and idx.EquipEmote
                if type(origEq)=="function"then
                    state.OrigEquipEmote=origEq
                    ec.EquipEmote=function(self,slot,name,...)
                        if config.UnlockCosmetics and state.Alive then
                            local owned=name and state.OrigOwns(cl,pdc:Get("CosmeticInventory"),name)
                            if name and not owned then
                                state.Emotes[slot]=name
                                apply_local_emotes()
                                save_cosmetics()
                                return
                            end
                            if state.Emotes[slot]then
                                state.Emotes[slot]=nil
                                local eqT=pdc and pdc.CurrentData and pdc:Get("EquippedEmotes")
                                if eqT and state.RealEmotes[slot]~=nil then eqT[slot]=state.RealEmotes[slot]or nil end
                                state.RealEmotes[slot]=nil
                                replicate_data("EquippedEmotes")
                                save_cosmetics()
                                if not name then return end
                            end
                        end
                        return origEq(self,slot,name,...)
                    end
                end
            end
            if pdc and pdc.CurrentData then
                connect(pdc:GetDataChangedSignal("WeaponInventory"):Connect(function()
                    if state.Alive then task.defer(apply_local_cosmetics)end
                end))
                connect(pdc:GetDataChangedSignal("EquippedEmotes"):Connect(function()
                    if state.Alive then task.defer(apply_local_emotes)end
                end))
            end
        end
        if enabled then
            apply_local_cosmetics()
            apply_local_emotes()
        else
            restore_local_cosmetics()
            restore_local_emotes()
        end
    end)
end

local DEVICES={PC="MouseKeyboard",Mobile="Touch",Console="Gamepad",VR="VR"}

local function apply_device()
    if not state.FighterCtrl then
        local ps=local_player:FindFirstChild("PlayerScripts")
        local ctrls=ps and ps:FindFirstChild("Controllers")
        state.FighterCtrl=req_mod(ctrls and ctrls:FindFirstChild("FighterController"))
    end
    local fc=state.FighterCtrl
    if not fc then return end
    if fc._ReplicateControls and not state.OrigRepControls then
        state.OrigRepControls=fc._ReplicateControls
        fc._ReplicateControls=function(self,...)
            local dev=state.Alive and DEVICES[config.SpoofDevice]
            if not dev then return state.OrigRepControls(self,...)end
            if not self.LocalFighter then return end
            task.delay(.2,function()
                if state.Alive and DEVICES[config.SpoofDevice]==dev then
                    local r=replicated:FindFirstChild("Remotes")
                    local rep=r and r:FindFirstChild("Replication")
                    local f=rep and rep:FindFirstChild("Fighter")
                    local sc=f and f:FindFirstChild("SetControls")
                    if sc then pcall(sc.FireServer,sc,dev)end
                end
            end)
        end
    end
    if fc.LocalFighter then pcall(fc._ReplicateControls,fc)end
end

local function claim_rewards()
    local rems=replicated:FindFirstChild("Remotes")
    local data=rems and rems:FindFirstChild("Data")
    if not data then return end
    for _,name in ipairs({"ClaimLoginReward","ClaimGroupReward","ClaimLikeReward","ClaimFavoriteReward","ClaimNotificationsReward","ClaimWelcomeBackGift"})do
        local r=data:FindFirstChild(name)
        if r then
            if r:IsA("RemoteFunction")then task.spawn(pcall,r.InvokeServer,r)else pcall(r.FireServer,r)end
        end
    end
end

local function unload()
    if not state.Alive then return end
    state.Alive=false
    if state.MouseUnlockCleanup then state.MouseUnlockCleanup()end
    for _,c in ipairs(state.Connections)do pcall(function()c:Disconnect()end)end
    table.clear(state.Connections)
    if state.DesyncCF then local r=local_root()if r then r.CFrame=state.DesyncCF end state.DesyncCF=nil end
    if state.UtilMod and state.OrigUtilRaycast then state.UtilMod.Raycast=state.OrigUtilRaycast end
    for lf in pairs(state.HookedFighters)do pcall(rawset,lf,"Input",nil)end
    if state.FighterCtrl and state.OrigRepControls then
        pcall(rawset,state.FighterCtrl,"_ReplicateControls",nil)
        if state.FighterCtrl.LocalFighter then pcall(state.FighterCtrl._ReplicateControls,state.FighterCtrl)end
    end
    local kr,ks,krf=config.NoRecoil,config.NoSpread,config.RapidFire
    config.NoRecoil,config.NoSpread,config.RapidFire=false,false,false
    pcall(apply_gun_mods)
    config.NoRecoil,config.NoSpread,config.RapidFire=kr,ks,krf
    pcall(update_server_vis,nil)
    if state.CosLib and state.OrigOwns then
        state.CosLib.OwnsCosmetic=state.OrigOwns
        state.CosLib.OwnsCosmeticForSomething=state.OrigOwnsAny
    end
    if state.EqMod and state.OrigSelectCos then pcall(rawset,state.EqMod,"SelectCosmetic",nil)end
    if state.VMMod and state.OrigVMGet then state.VMMod.Get=state.OrigVMGet end
    if state.ECMod and state.OrigEquipEmote then pcall(rawset,state.ECMod,"EquipEmote",nil)end
    pcall(restore_local_cosmetics)
    pcall(restore_local_emotes)
    if state.FlyBV then state.FlyBV:Destroy()end
    if state.OriginalAutoRotate~=nil then local h=local_hum()if h then h.AutoRotate=state.OriginalAutoRotate end end
    pcall(function()network_client:SetOutgoingKBPSLimit(0)end)
    if state.FOVBound then state.FOVBound=false pcall(function()run_service:UnbindFromRenderStep("AxisRivalsFOV")end)end
    pcall(restore_vm_chams)
    if state.LightOrig then
        pcall(function()
            lighting.Brightness=state.LightOrig.Brightness lighting.Ambient=state.LightOrig.Ambient
            lighting.OutdoorAmbient=state.LightOrig.OutdoorAmbient lighting.FogColor=state.LightOrig.FogColor
            lighting.FogEnd=state.LightOrig.FogEnd lighting.FogStart=state.LightOrig.FogStart
            lighting.ClockTime=state.LightOrig.ClockTime lighting.GlobalShadows=state.LightOrig.GlobalShadows
        end)
    end
    if state.CustomSkyObj then state.CustomSkyObj:Destroy() state.CustomSkyObj=nil end
    if state.OrigSky then pcall(function()state.OrigSky.Parent=lighting end)end
    if state.RainPart then state.RainPart:Destroy() state.RainPart=nil state.RainEmitter=nil end
    if config.ThirdPerson then config.ThirdPerson=false pcall(apply_third_person)end
    if state.OriginalFOV and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView=state.OriginalFOV end
    for _,entry in pairs(state.Esp)do
        entry.Box:Destroy() entry.HpBg:Destroy() entry.Name:Destroy() entry.Dist:Destroy() entry.Weapon:Destroy() entry.Tracer:Destroy()
        for _,ln in ipairs(entry.Skel)do ln:Destroy()end
    end
    for _,hl in pairs(state.Chams)do hl:Destroy()end
    overlay:Destroy()
    if state.MobileGui then state.MobileGui:Destroy() state.MobileGui=nil end
    if state.UI and state.UI.Library and state.UI.Library.Holder then
        pcall(function()state.UI.Library.Holder.Instance:Destroy()end)
    end
end

env.AxisRivalsCleanup=unload

local function set_config(key,value)
    config[key]=value
    if (key=="SilentAim"or key=="Ragebot"or key=="BulletTracers"or key=="MagicBullet"or key=="BulletManipulation")and value then task.spawn(install_silent_aim)end
    if key=="NoRecoil"or key=="NoSpread"or key=="RapidFire"then pcall(apply_gun_mods)end
    if key=="ServerVisualizer"and not value then pcall(update_server_vis,nil)end
    if key=="AntiFlash"and value then install_antiflash()end
    if key=="UnlockCosmetics"then unlock_cosmetics(value)end
    if key=="SpoofDevice"then pcall(apply_device)end
    if key=="CameraFOV"then pcall(sync_fov_bind)end
    if key=="ThirdPerson"then pcall(apply_third_person)end
    if key=="Fullbright"or key=="NoShadows"or key=="WorldTint"or key=="WorldTintColor"or key=="CustomFog"or key=="FogColor"or key=="FogStart"or key=="FogEnd"or key=="NoFog"or key=="CustomTime"or key=="TimeOfDay"then pcall(apply_world_visuals)end
    if key=="CustomSky"or key=="SkyPreset"then pcall(apply_sky)end
    if key=="Rain"or key=="RainColor"or key=="RainIntensity"then pcall(apply_rain)end
    if key=="GunChams"or key=="HandChams"or key=="GunChamsMaterial"or key=="HandChamsMaterial"then pcall(apply_vm_chams)end
end

if not game:IsLoaded()then game.Loaded:Wait()end
if config.AntiFlash then task.defer(install_antiflash)end

local okUI,ui=pcall(function()
    return assert(loadstring(Sources.UI))()({Config=config,State=state,Set=set_config,Unload=unload,ClaimRewards=claim_rewards,Connect=connect})
end)
if okUI then state.UI=ui else state.Errors.UI=tostring(ui) warn("[AxisRivals] UI error: "..tostring(ui)) end

connect(local_player.OnTeleport,function(tpState)
    if tpState==Enum.TeleportState.Started then ensure_tp_queued()end
end)

connect(input_service.JumpRequest,function()
    if state.Alive and config.InfiniteJump then
        local h=local_hum()
        if h and h.Health>0 then h:ChangeState(Enum.HumanoidStateType.Jumping)end
    end
end)

connect(run_service.RenderStepped,function()
    if not state.Alive then return end
    guarded("visuals",render_visuals)
    guarded("combat",step_combat)
end)

connect(run_service.Heartbeat,function(dt)
    if not state.Alive then return end
    guarded("movement",step_movement,dt)
end)
