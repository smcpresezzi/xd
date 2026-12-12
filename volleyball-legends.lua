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
    local window=library:Window({Name="",SubName="",Logo=getcustomasset(logo),Wordmark=true,GameName="Volleyball Legends"})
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
    runService:BindToRenderStep("AxisVolleyMouseUnlock",Enum.RenderPriority.Camera.Value+1,syncMouse)
    state.MouseUnlockCleanup=function()
        runService:UnbindFromRenderStep("AxisVolleyMouseUnlock")
        window.IsOpen=false
        syncMouse()
    end
    local controls={}
    local bindsReady=false
    local refreshVisibility=function()end
    local bound={AutoReceive=true,AutoDive=true,AutoSet=true,AutoSpike=true,AutoBlock=true,AutoServe=true,AutoPosition=true,SilentAim=true,AutoPlay=true,AutoAbility=true,AutoJumpSet=true,MovementBoost=true,HitboxExpander=true}
    local function toggle(section,key,name,color)
        local bind
        local control=section:Toggle({Name=name,Flag="VL_"..key,Default=config[key],Callback=function(value)
            context.Set(key,value)
            if bind then
                bind.Toggled=value
                local flag=library.Flags["VL_"..key.."Key"]
                if type(flag)=="table"then flag.Toggled=value end
            end
            refreshVisibility()
        end})
        controls[key]=control
        if bound[key]then
            bind=control:GetBind({Flag="VL_"..key.."Key",Default=Enum.KeyCode.Backspace,Mode="Toggle",Callback=function(value)
                if bindsReady and not library.RestoringConfig then control:Set(value)end
            end})
            bind.Toggled=config[key]
        end
        if color then control:Colorpicker({Flag="VL_"..color,Default=config[color],Alpha=1,Callback=function(value)config[color]=value end})end
        return control
    end
    local function slider(section,key,name,minimum,maximum,step)
        local control=section:Slider({Name=name,Flag="VL_"..key,Default=config[key],Min=minimum,Max=maximum,Decimals=step or 1,Callback=function(value)context.Set(key,value)refreshVisibility()end})
        controls[key]=control
    end
    local function dropdown(section,key,name,items)
        local control=section:Dropdown({Name=name,Flag="VL_"..key,Default=config[key],Items=items,Callback=function(value)context.Set(key,value)refreshVisibility()end})
        controls[key]=control
    end
    local function multi(section,key,name,items)
        local control=section:Dropdown({Name=name,Flag="VL_"..key,Default=config[key],Items=items,Multi=true,
            Callback=function(value)context.Set(key,table.clone(value))end})
        controls[key]=control
    end
    local autoplay=window:Page({Name="Auto Play",Icon="7734051052"})
    local play=autoplay:Section({Name="Auto play",Side=1})
    toggle(play,"AutoPlay","Auto play")
    dropdown(play,"PlayMode","Mode",{"Legit","Blatant"})
    dropdown(play,"PlayRole","Role",{"Balanced","Defender","Setter","Attacker"})
    toggle(play,"ManualOverride","Manual movement override")
    toggle(play,"ManualActionPriority","Manual action priority")
    toggle(play,"PauseMenu","Pause with menu open")
    slider(play,"Reaction","Reaction (ms)",0,250,5)
    slider(play,"ReactionVariance","Timing variation (ms)",0,80,5)
    local actions=autoplay:Section({Name="Actions",Side=2})
    toggle(actions,"PlayReceive","Receive")
    toggle(actions,"PlaySet","Set")
    toggle(actions,"PlayDive","Dive")
    toggle(actions,"PlaySpike","Spike")
    toggle(actions,"PlayBlock","Block")
    toggle(actions,"PlayServe","Serve")
    local tactics=autoplay:Section({Name="Coverage",Side=2})
    slider(tactics,"CoverDepth","Defensive depth",8,40,1)
    slider(tactics,"TeamSpacing","Teammate spacing",0,10,.5)
    local defense=window:Page({Name="Defense",Icon="7734056608"})
    local receive=defense:Section({Name="Receive",Side=1})
    toggle(receive,"AutoReceive","Auto receive")
    dropdown(receive,"ReceiveMode","Mode",{"Legit","Blatant"})
    toggle(receive,"IgnoreOut","Ignore out balls")
    dropdown(receive,"GroundPriority","Ground action",{"Auto","Receive","Set"})
    slider(receive,"ReceivePower","Receive power (%)",25,100,1)
    slider(receive,"ReceiveLead","Contact lead (ms)",20,180,5)
    local dive=defense:Section({Name="Dive",Side=2})
    toggle(dive,"AutoDive","Auto dive")
    dropdown(dive,"DiveMode","Mode",{"Legit","Blatant"})
    slider(dive,"DiveRange","Dive distance",5,22,.5)
    slider(dive,"DiveLead","Dive lead (ms)",80,400,10)
    slider(dive,"DiveStrength","Blatant dive strength",.5,1.5,.05)
    local attack=window:Page({Name="Attack",Icon="134242818164054"})
    local sets=attack:Section({Name="Set",Side=1})
    toggle(sets,"AutoSet","Auto set")
    dropdown(sets,"SetTarget","Target",{"Teammate","Forward","Camera"})
    toggle(sets,"AutoJumpSet","Jump set")
    slider(sets,"SetPower","Set power (%)",25,100,1)
    local aim=attack:Section({Name="Aim",Side=1})
    dropdown(aim,"AttackMode","Mode",{"Legit","Blatant"})
    toggle(aim,"VisibleAim","Visible aim")
    slider(aim,"AimTurnSpeed","Turn speed",4,40,1)
    toggle(aim,"SilentAim","Silent aim")
    dropdown(aim,"AimPlacement","Placement",{"Open court","Left","Right","Deep","Short"})
    toggle(aim,"KeepShotsIn","Keep shots in court")
    slider(aim,"ShotMargin","Court margin",2,10,.5)
    slider(aim,"NetClearance","Net clearance",.25,3,.25)
    local spike=attack:Section({Name="Spike",Side=2})
    toggle(spike,"AutoSpike","Auto spike")
    toggle(spike,"AutoJump","Auto jump")
    toggle(spike,"StrongSpike","High contact")
    slider(spike,"SpikeHeight","Contact height",1.5,4.5,.1)
    slider(spike,"SpikeTolerance","Height tolerance",.5,2,.1)
    slider(spike,"SpikePeakSpeed","Rise speed limit",2,15,1)
    slider(spike,"SpikeReach","Contact distance",2,6,.25)
    slider(spike,"SpikePower","Spike power (%)",25,100,1)
    slider(spike,"SpikeTilt","Forward tilt",0,1,.05)
    slider(spike,"JumpRange","Jump distance",3,12,.5)
    slider(spike,"JumpHeightLimit","Ball height",8,26,.5)
    toggle(spike,"HitboxExpander","Hitbox expander")
    slider(spike,"HitboxSize","Hitbox size",1,2,.05)
    dropdown(spike,"HitboxPriority","Contact priority",{"Smart","Reach","Power"})
    local ability=attack:Section({Name="Ability",Side=2})
    toggle(ability,"AutoAbility","Auto ability")
    slider(ability,"AbilityRange","Activation range",8,45,1)
    local net=window:Page({Name="Net & Serve",Icon="7733799969"})
    local block=net:Section({Name="Block",Side=1})
    toggle(block,"AutoBlock","Auto block")
    dropdown(block,"BlockMode","Mode",{"Legit","Blatant"})
    slider(block,"BlockRange","Net distance",3,14,.5)
    local serve=net:Section({Name="Serve",Side=2})
    toggle(serve,"AutoServe","Auto serve")
    dropdown(serve,"ServeMode","Mode",{"Legit","Blatant"})
    toggle(serve,"PerfectServe","Perfect serve")
    dropdown(serve,"ServeHit","Serve hit",{"Jump spike","Standing bump"})
    slider(serve,"ServePower","Serve power (%)",50,100,1)
    local movement=window:Page({Name="Movement",Icon="7734051052"})
    local position=movement:Section({Name="Positioning",Side=1})
    toggle(position,"AutoPosition","Auto position")
    dropdown(position,"PositionMode","Mode",{"Legit","Blatant"})
    toggle(position,"ClosestOnly","Closest only")
    toggle(position,"ReturnToSpot","Return to spot")
    slider(position,"PositionRange","Maximum travel",5,65,1)
    position:Button({Name="Save return spot",Callback=context.SaveSpot})
    local smoothing=movement:Section({Name="Movement",Side=2})
    slider(smoothing,"MoveSmoothing","Acceleration",4,25,1)
    slider(smoothing,"TargetSmoothing","Target smoothing",2,15,.5)
    slider(smoothing,"ArrivalRadius","Stop distance",.5,4,.1)
    slider(smoothing,"ReplanThreshold","Target tolerance",.5,4,.1)
    toggle(smoothing,"MovementBoost","Movement boost")
    slider(smoothing,"MoveMultiplier","Speed multiplier",1,1.5,.05)
    local visuals=window:Page({Name="Visuals",Icon="100033680381365"})
    local players=visuals:Section({Name="Players",Side=1})
    toggle(players,"PlayerESP","Boxes","EnemyColor")
    toggle(players,"PlayerNames","Names","NameColor")
    toggle(players,"PlayerHealth","Health","HealthColor")
    toggle(players,"PlayerDistance","Distance","DistanceColor")
    toggle(players,"PlayerSkeletons","Skeletons","SkeletonColor")
    slider(players,"SkeletonThickness","Skeleton thickness",1,4,.1)
    toggle(players,"PlayerTracers","Tracers","TracerColor")
    dropdown(players,"TracerOrigin","Tracer origin",{"Bottom","Center","Top"})
    slider(players,"TracerThickness","Tracer thickness",1,4,.1)
    toggle(players,"ShowTeammates","Teammates","TeamColor")
    toggle(players,"AttackWarning","Spike warning","WarningColor")
    slider(players,"WarningRange","Warning distance",10,60,1)
    slider(players,"ESPDistance","Maximum distance",50,2000,25)
    slider(players,"ESPTextSize","Text size",10,18,1)
    local chams=visuals:Section({Name="Chams",Side=2})
    toggle(chams,"PlayerChams","Material chams","ChamsColor")
    dropdown(chams,"ChamsMaterial","Material",{"SmoothPlastic","Plastic","Neon","ForceField","Glass","Metal","DiamondPlate","Foil","Wood","Marble","Ice","Fabric"})
    slider(chams,"ChamsTransparency","Transparency",0,.9,.05)
    toggle(chams,"PlayerGlow","Glow","GlowColor")
    slider(chams,"GlowIntensity","Glow intensity",.1,1,.05)
    toggle(chams,"PlayerShader","Shader chams","ShaderColor")
    slider(chams,"ShaderIntensity","Shader intensity",.1,1,.05)
    slider(chams,"ChamsDistance","Maximum distance",50,800,25)
    local ball=visuals:Section({Name="Ball",Side=2})
    toggle(ball,"BallHighlight","Ball highlight","BallColor")
    toggle(ball,"BallInfo","Ball speed & distance")
    toggle(ball,"LandingSpot","Landing spot","BallColor")
    slider(ball,"LandingSize","Marker size",2,8,.25)
    slider(ball,"LandingOpacity","Marker opacity",.1,1,.05)
    toggle(ball,"BallPath","Flight path","PathColor")
    toggle(ball,"PredictionText","Prediction text")
    slider(ball,"PathThickness","Path thickness",.03,.25,.01)
    slider(ball,"PathOpacity","Path opacity",.1,1,.05)
    slider(ball,"PredictionHorizon","Prediction horizon",1,5,.25)
    local assists=visuals:Section({Name="Assists",Side=1})
    toggle(assists,"AimMarker","Aim target","MarkerColor")
    toggle(assists,"CoverMarker","Coverage target","MarkerColor")
    toggle(assists,"ContactBox","Contact bounds","MarkerColor")
    local world=visuals:Section({Name="World",Side=1})
    toggle(world,"CustomLighting","Custom lighting")
    slider(world,"Brightness","Brightness",0,5,.1)
    slider(world,"ClockTime","Time of day",0,24,.25)
    toggle(world,"RemoveFog","Remove fog")
    toggle(world,"CustomFOV","Custom FOV")
    slider(world,"FieldOfView","Field of view",50,110,1)
    local cosmetics=window:Page({Name="Appearance",Icon="7734056608"})
    local models=cosmetics:Section({Name="Custom models",Side=1})
    toggle(models,"CustomModel","Custom model")
    dropdown(models,"ModelPreset","Preset",{"Baby Sponge","Triple T","Mega Skipper","Chunky Triple T","Mama Coco Suit","Mini Cristiano Ronaldo","Hulk","Terence Bird","Snow Leopard Mei Mei","Little Kitten"})
    local skins=cosmetics:Section({Name="Ball skins",Side=2})
    toggle(skins,"LocalBallSkin","Local ball skin")
    dropdown(skins,"BallSkin","Ball",context.Skins)
    library:CreateSettingsPage(window)
    local nativeUnload=library.Unload
    function library:Unload()
        if state.Alive then context.Unload()else nativeUnload(self)end
    end
    local function updateBlocker(gui,button)
        if button.Parent then button.Modal=gui.Enabled and window.IsOpen end
    end
    local blockers={}
    for _,gui in ipairs(library.Holder.Instance.Parent:GetDescendants())do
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
    refreshVisibility=function()
        local function visible(key,value)local control=controls[key]if control and control.SetVisibility then control:SetVisibility(value)end end
        local attackMode=config.AutoPlay and config.PlayMode or config.AttackMode
        local diveMode=config.AutoPlay and config.PlayMode or config.DiveMode
        local positionMode=config.AutoPlay and config.PlayMode or config.PositionMode
        visible("SilentAim",attackMode=="Blatant")
        visible("HitboxExpander",attackMode=="Blatant")
        visible("HitboxSize",attackMode=="Blatant"and config.HitboxExpander)
        visible("HitboxPriority",attackMode=="Blatant"and config.HitboxExpander)
        local power=not(attackMode=="Blatant"and config.HitboxExpander and config.HitboxPriority=="Reach")
        visible("StrongSpike",power)
        for _,key in ipairs({"SpikeHeight","SpikeTolerance","SpikePeakSpeed","SpikeReach"})do visible(key,power and config.StrongSpike)end
        visible("DiveStrength",diveMode=="Blatant")
        visible("MovementBoost",positionMode=="Blatant")
        visible("MoveMultiplier",positionMode=="Blatant"and config.MovementBoost)
        visible("Brightness",config.CustomLighting)visible("ClockTime",config.CustomLighting)
        visible("FieldOfView",config.CustomFOV)
    end
    refreshVisibility()
    window:Init()
    bindsReady=true
    library.MenuKeybind=tostring(Enum.KeyCode.RightShift)
    return {Library=library,Window=window,Controls=controls}
end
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
]====]
}
local env=getgenv()
local previousProfiles=env.AxisVolleyball and env.AxisVolleyball.LaunchProfiles
local previousConfig=env.AxisVolleyball and env.AxisVolleyball.Config or env.AxisVolleyRecoveryConfig
if previousConfig then previousConfig=table.clone(previousConfig)end
if env.AxisVolleyRecoveryConfig and previousConfig then previousConfig.AutoPlay=false end
if type(env.AxisVolleyballUnload)=="function"then env.AxisVolleyballUnload()end
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RF=game:GetService("ReplicatedFirst")
local Run=game:GetService("RunService")
local Tags=game:GetService("CollectionService")
local Input=game:GetService("UserInputService")
local player=Players.LocalPlayer
local C={AutoReceive=false,IgnoreOut=true,ReceiveLead=70,AutoDive=false,DiveRange=16,DiveLead=200,
    AutoSet=false,SetTarget="Teammate",AutoSpike=false,AutoJump=true,SilentAim=false,AimPlacement="Open court",
    HitboxExpander=false,HitboxSize=1.2,AutoBlock=false,BlockRange=8,AutoServe=false,PerfectServe=true,ServePower=100,
    AutoPosition=false,ClosestOnly=true,ReturnToSpot=true,PositionRange=40,Quality="Adaptive",PredictionHorizon=4,
    LandingSpot=false,BallPath=false,PredictionText=false,BallHighlight=false,PlayerESP=false,TeamCheck=true,
    BallColor=Color3.fromRGB(45,140,255),PathColor=Color3.fromRGB(45,140,255),PlayerColor=Color3.fromRGB(255,85,110),
    CustomModel=false,ModelPreset="Baby Sponge",LocalBallSkin=false,BallSkin="Default"}
C.HitboxPriority="Smart"
C.KeepShotsIn=true C.ShotMargin=4 C.NetClearance=1
C.StrongSpike=true C.SpikeHeight=3 C.SpikeTolerance=1.5 C.SpikePeakSpeed=8 C.SpikeReach=4.5 C.ServeHit="Jump spike"
C.ManualActionPriority=true C.GroundPriority="Auto" C.SpikePower=100 C.ReceivePower=100 C.SetPower=85 C.SpikeTilt=.75
C.AutoPlay=false C.PlayMode="Legit" C.PlayRole="Balanced"
C.PlayReceive=true C.PlaySet=true C.PlayDive=true C.PlaySpike=true C.PlayBlock=true C.PlayServe=true
C.ReceiveMode="Legit" C.DiveMode="Legit" C.AttackMode="Legit" C.BlockMode="Legit" C.ServeMode="Legit" C.PositionMode="Legit"
C.Reaction=70 C.ReactionVariance=20 C.ManualOverride=true C.PauseMenu=false
C.MoveSmoothing=12 C.TargetSmoothing=7 C.ArrivalRadius=1.5 C.ReplanThreshold=1.6 C.CoverDepth=22 C.TeamSpacing=5
C.MovementBoost=false C.MoveMultiplier=1.2 C.DiveStrength=1 C.JumpHeightLimit=18 C.JumpRange=7
C.AutoJumpSet=false C.AutoAbility=false C.AbilityRange=24
C.PlayerNames=false C.PlayerHealth=false C.PlayerDistance=false C.PlayerSkeletons=false C.PlayerTracers=false
C.PlayerChams=false C.PlayerGlow=false C.PlayerShader=false C.AttackWarning=false C.ShowTeammates=false
C.ESPDistance=800 C.SkeletonThickness=1.2 C.TracerThickness=1.2 C.TracerOrigin="Bottom" C.ESPTextSize=12
C.ChamsDistance=300 C.VisibleAim=true C.AimTurnSpeed=18
C.ChamsMaterial="Neon" C.ChamsTransparency=.45 C.GlowIntensity=.8 C.ShaderIntensity=.6 C.VisualRate=30 C.WarningRange=35
C.EnemyColor=Color3.fromRGB(255,85,110) C.TeamColor=Color3.fromRGB(80,185,255)
C.NameColor=Color3.fromRGB(235,235,240) C.HealthColor=Color3.fromRGB(80,220,130) C.DistanceColor=Color3.fromRGB(190,195,205)
C.SkeletonColor=Color3.fromRGB(235,235,240) C.TracerColor=Color3.fromRGB(45,140,255) C.WarningColor=Color3.fromRGB(255,175,70)
C.ChamsColor=Color3.fromRGB(70,150,255) C.GlowColor=Color3.fromRGB(45,140,255) C.ShaderColor=Color3.fromRGB(140,90,255)
C.PathThickness=.065 C.PathOpacity=.8 C.LandingSize=3.8 C.LandingOpacity=.6 C.BallInfo=false
C.AimMarker=false C.CoverMarker=false C.ContactBox=false C.MarkerColor=Color3.fromRGB(80,220,160)
C.CustomLighting=false C.Brightness=2 C.ClockTime=14 C.RemoveFog=false C.CustomFOV=false C.FieldOfView=80
local S={Alive=true,Errors={},Connections={},Cleanups={},Status="Connecting",LastAction=0,NextAction=0,SampleAt=0,
    CacheAt=0,Ping=0,Prediction=nil,Ball=nil,Root=nil,Spot=nil,Moving=false,JumpAt=0,ServeAt=0,ServeStage=0}
local Native={}
local UI,Appearance,PlayerVisuals
local cancelOwned=function()end
S.Config=C
S.Counters={Actions=0,Contacts=0,DriveFrames=0}
S.Actors={}
S.LaunchProfiles=previousProfiles or {}
local rng=Random.new()
local function connect(signal,fn)
    local connection=signal:Connect(fn)
    table.insert(S.Connections,connection)
    return connection
end
local function gameCall(fn,...)
    local setter=setthreadidentity or setidentity
    local getter=getthreadidentity or getidentity
    local previous=getter and getter()or 8
    if setter then setter(2)end
    local result=table.pack(pcall(fn,...))
    if setter then setter(previous)end
    if not result[1]then error(result[2],0)end
    return table.unpack(result,2,result.n)
end
local function protect(name,fn,...)
    local result=table.pack(pcall(fn,...))
    if not result[1]then S.Errors[name]=tostring(result[2])return nil end
    S.Errors[name]=nil
    return table.unpack(result,2,result.n)
end
local function restoreSpeed()
    local h=S.SpeedHumanoid
    if h and h.Parent and S.SpeedApplied and math.abs(h.WalkSpeed-S.SpeedApplied)<.01 then h.WalkSpeed=S.SpeedBase end
    S.SpeedApplied=nil S.SpeedBase=nil S.SpeedHumanoid=nil
end
local function restoreMovement()
    if S.Moving and player.Character then
        local humanoid=player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid:Move(Vector3.zero,false)end
    end
    restoreSpeed()
    S.Moving=false S.MoveGoal=nil S.CoverTarget=nil S.SmoothedGoal=nil S.MoveDirection=Vector3.zero
end
local function unload()
    if not S.Alive then return end
    S.Alive=false
    pcall(gameCall,cancelOwned,"Unload")
    restoreMovement()
    for _,connection in ipairs(S.Connections)do connection:Disconnect()end
    for i=#S.Cleanups,1,-1 do pcall(S.Cleanups[i])end
    if Appearance then Appearance.Cleanup()end
    if S.MouseUnlockCleanup then S.MouseUnlockCleanup()end
    if UI then UI.Library:Unload()elseif S.Library then S.Library:Unload()end
    if env.AxisVolleyball==S then env.AxisVolleyball=nil env.AxisVolleyballUnload=nil end
end
env.AxisVolleyball=S
env.AxisVolleyballUnload=unload
local function cell(name)
    local states=Native.Handlers and Native.Handlers.States
    local fn=states and states[name]
    return type(fn)=="function"and fn()or nil
end
local function root()
    local character=player.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end
local function flat(v)return Vector3.new(v.X,0,v.Z)end
local function unit(v)return v.Magnitude>.001 and v.Unit or Vector3.zero end
local function ownSide(position)
    if not S.Net then return false end
    local team=player.Team
    if Native.Gamemode.Current()==Native.Gamemode.Types.Training then
        return S.Root and (position.Z-S.Net.Position.Z)*(S.Root.Position.Z-S.Net.Position.Z)>=0
    end
    local index=team and team:GetAttribute("Index")
    return index==1 and position.Z<=S.Net.Position.Z or index==2 and position.Z>=S.Net.Position.Z
end
local function canMove()
    local r=S.Root
    local humanoid=r and r.Parent and r.Parent:FindFirstChildOfClass("Humanoid")
    return r and humanoid and humanoid.Health>0 and not r.Anchored and cell("IsPlaying")
        and not cell("IsStunned")and cell("RoundState")~=Native.Game.State.End and not r.Parent:GetAttribute("IsWatchingCharacter")
end
local function manualActionHeld()
    if not C.ManualActionPriority then return false end
    if Native.MoveBinding and Native.MoveBinding.AdvancedChargeAction then return true end
    if Native.Handlers and Native.Handlers.Values.ChargeInput then return true end
    return Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)or Input:IsKeyDown(Enum.KeyCode.Q)
        or Input:IsKeyDown(Enum.KeyCode.E)or Input:IsKeyDown(Enum.KeyCode.Space)or Input:IsKeyDown(Enum.KeyCode.LeftControl)
end
local function ready()
    return canMove()and not cell("IsBusy")and not cell("IsServing")and not cell("IsDiving")
        and not Native.Orchestrator.isOnCooldown()and not S.ActionTicket and not manualActionHeld()and os.clock()>=S.NextAction
end
local function legal(move,position)
    if Native.ServeRules.isMoveInvalidOnServe(player,move)then return false end
    if Native.MoveGame.isHitboxSkipped(move)or Native.MoveGame.isOtherTeammateServing()then return false end
    return Native.Physics.canInteract(player,move,position)
end
local playKeys={AutoReceive="PlayReceive",AutoSet="PlaySet",AutoSpike="PlaySpike",AutoBlock="PlayBlock",AutoDive="PlayDive",AutoServe="PlayServe"}
local function enabled(key)
    if C.AutoPlay then return C[playKeys[key]]==true end
    return C[key]==true
end
local function blatant(category)
    return (C.AutoPlay and C.PlayMode or C[category.."Mode"])=="Blatant"
end
local function expandedReach()
    return blatant("Attack")and C.HitboxExpander and C.HitboxPriority=="Reach"
end
local function expandedTracking()
    return blatant("Attack")and C.HitboxExpander and C.HitboxPriority~="Power"
end
local function reactionReady()
    local timestamp=RS:GetAttribute("LastHitTimestamp")
    if S.TouchTimestamp~=timestamp then
        S.TouchTimestamp=timestamp
        local delay=C.Reaction/1000+rng:NextNumber(-C.ReactionVariance,C.ReactionVariance)/1000
        S.ReactAt=os.clock()+math.max(0,delay-math.min(S.Ping,.08))
    end
    return os.clock()>=(S.ReactAt or 0)
end
local function geometry(move)
    local special=cell("Special")
    local hitbox=Native.Hitbox.get({Special=special,MoveId=move})
    if not hitbox then return nil end
    local size,offset=hitbox.Size,hitbox.Offset
    local a,b=Native.StyleSpecial.computeSpecialHitboxParams(move)
    size=a or size
    if b then offset=offset+b end
    if hitbox.Custom and hitbox.Custom.AdjustBoundsLocal then offset,size=hitbox.Custom.AdjustBoundsLocal(offset,size)end
    if blatant("Attack")and C.HitboxExpander and move=="Spike"then size*=math.clamp(C.HitboxSize,1,2)end
    local transform=S.Root.CFrame*offset
    local ok,joint=pcall(Native.TiltJoint.get,S.Root.Parent)
    if ok and joint then transform=S.Root.CFrame*joint:GetC0().Rotation*offset end
    return transform,size
end
local function effectiveSpikeReach()
    if expandedTracking()then
        local cf,size=geometry("Spike")
        if cf then return math.max(C.SpikeReach,math.max(size.X,size.Z)*.5+Native.Physics.getBallRadius()+flat(cf.Position-S.Root.Position).Magnitude)end
    end
    return C.SpikeReach
end
local function intersects(position,cf,size,radius)
    local q=cf:PointToObjectSpace(position)
    local h=size*.5
    return (q-Vector3.new(math.clamp(q.X,-h.X,h.X),math.clamp(q.Y,-h.Y,h.Y),math.clamp(q.Z,-h.Z,h.Z))).Magnitude<=radius
end
local function activeBall()
    local best,distance=nil,math.huge
    for _,object in pairs(Native.Balls.ActiveBalls)do
        local model=object.Ball
        if model and model.Parent and model.PrimaryPart then
            local d=(model.PrimaryPart.Position-S.Root.Position).Magnitude
            if d<distance then best=object distance=d end
        end
    end
    return best
end
local function refreshCache()
    S.Net=cell("Net")
    if not S.Net then
        for _,net in ipairs(Tags:GetTagged("Net"))do
            if net:IsA("BasePart")and net:IsDescendantOf(workspace)then S.Net=net break end
        end
    end
    S.Court=Native.Physics._getCourtlines()
    S.Peers={}
    S.Actors={}
    for _,peer in ipairs(Players:GetPlayers())do
        local r=peer.Character and peer.Character:FindFirstChild("HumanoidRootPart")
        local h=r and r.Parent:FindFirstChildOfClass("Humanoid")
        if peer~=player and r and h and h.Health>0 then
            table.insert(S.Peers,{Player=peer,Root=r,Team=peer.Team})
            local index=Native.State.get(peer,Native.State.Id.Gameplay,"Position")
            local threat=peer.Character:GetAttribute("Jumping")==true and S.Net and math.abs(r.Position.Z-S.Net.Position.Z)<18
            table.insert(S.Actors,{Character=peer.Character,Root=r,Friendly=peer.Team==player.Team,Name=peer.DisplayName,
                Tags=index and {"Position "..tostring(index)}or {},Threat=threat})
        end
    end
    local ignore=Tags:GetTagged("BallNoCollide")
    for _,object in pairs(Native.Balls.ActiveBalls)do if object.Ball then table.insert(ignore,object.Ball)end end
    for _,peer in ipairs(Players:GetPlayers())do if peer.Character then table.insert(ignore,peer.Character)end end
    if S.VisualFolder then table.insert(ignore,S.VisualFolder)end
    local camera=workspace.CurrentCamera
    if camera then table.insert(ignore,camera)end
    S.CastParams.FilterDescendantsInstances=ignore
    S.Ping=math.clamp(player:GetNetworkPing(),0,.5)
end
local function predict(object)
    local p=object.Ball.PrimaryPart.Position
    local velocity=object.Velocity
    if typeof(velocity)~="Vector3"or velocity.Magnitude>1500 or velocity.X~=velocity.X or velocity.Y~=velocity.Y or velocity.Z~=velocity.Z then return nil end
    local radius=Native.Physics.getBallRadius()
    local gravity=Native.State.get(RS,Native.State.Id.Modifier,"BallGravity",Native.Game.Physics.Gravity)
    local acceleration=object.Acceleration or Vector3.zero
    local jerk=object.Jerk or Vector3.zero
    local gm=object.GravityMultiplier or 1
    local horizon=math.clamp(C.PredictionHorizon,1,5)
    local step=C.Quality=="High"and 1/60 or C.Quality=="Low"and 1/20 or Input.TouchEnabled and 1/30 or 1/45
    local timeScale=math.clamp(RS:GetAttribute("GlobalTimeScale")or 1,.05,4)
    local dt=step*timeScale
    local samples={{P=p,V=velocity,T=0}}
    local landing,landingTime,inCourt,normal
    for i=1,math.min(300,math.ceil(horizon/step))do
        velocity=velocity-Vector3.yAxis*(dt*gm*gravity)+dt*acceleration+dt*dt*.5*jerk
        local target=object.Target
        if target and target.Goal then
            local goal=target.Goal
            if typeof(goal)=="CFrame"then goal=goal.Position
            elseif typeof(goal)=="Instance"then goal=goal:IsA("Model")and goal:GetPivot().Position or goal.Position end
            if typeof(goal)=="Vector3"then
                local delta=goal+(target.Offset or Vector3.zero)-p
                local speed=math.min(target.MaxVelocity or 30,math.sqrt((target.MaxAcceleration or 100)*2*delta.Magnitude))
                local change=unit(delta)*speed-samples[#samples].V
                local limit=(target.MaxAcceleration or 100)*dt
                velocity=samples[#samples].V+unit(change)*math.min(change.Magnitude,limit)
            end
        end
        local travel=(velocity-Vector3.yAxis)*dt
        local hit=travel.Magnitude>.0001 and workspace:Spherecast(p,radius,travel,S.CastParams)or nil
        local elapsed=i*step
        if hit then
            if hit.Normal.Y>.65 and not hit.Instance:GetAttribute("IsNet")then
                landing=hit.Position
                landingTime=elapsed
                normal=hit.Normal
                inCourt=Native.Physics.isPositionInCourt(landing,hit.Instance,radius,normal)
                table.insert(samples,{P=landing+normal*radius,V=velocity,T=elapsed})
                break
            end
            velocity=(velocity-2*velocity:Dot(hit.Normal)*hit.Normal)*Native.Game.Physics.Bounciness*Native.Game.Physics.Friction
            p=hit.Position+hit.Normal*(radius+.025)
            gm=1
        else p+=velocity*dt end
        table.insert(samples,{P=p,V=velocity,T=elapsed})
    end
    return {Samples=samples,Landing=landing,Time=landingTime,InCourt=inCourt,Radius=radius,Object=object,At=os.clock()}
end
local function contact(move,prediction,lead)
    local cf,size=geometry(move)
    if not cf then return false end
    for _,point in ipairs(prediction.Samples)do
        if point.T>lead then break end
        local shifted=cf+flat(S.Root.AssemblyLinearVelocity)*point.T
        if intersects(point.P,shifted,size,prediction.Radius)then return legal(move,point.P)end
    end
    return false
end
local function closest(position)
    local own=(flat(S.Root.Position-position)).Magnitude
    for _,peer in ipairs(S.Peers or {})do
        if peer.Team==player.Team and peer.Root.Parent and flat(peer.Root.Position-position).Magnitude+1.5<own then return false end
    end
    return true
end
local function targetPoint(move,origin)
    if not S.Net or not S.Court then return nil end
    local court=S.Court
    local center=court.Position
    local half=court.Size*.5
    local sign=ownSide(S.Net.Position+Vector3.zAxis)and -1 or 1
    if move=="Set"then
        if C.SetTarget=="Camera"then return nil end
        if C.SetTarget=="Teammate"then
            local best,distance
            for _,peer in ipairs(S.Peers or {})do
                if peer.Team==player.Team and peer.Root.Parent and ownSide(peer.Root.Position)then
                    local d=flat(peer.Root.Position-origin).Magnitude
                    if d>4 and d<35 and(not distance or d<distance)then best=peer.Root distance=d end
                end
            end
            if best then
                local point=best.Position+flat(best.AssemblyLinearVelocity)*.25
                local margin=math.clamp(C.ShotMargin,2,10)
                local z=math.clamp(point.Z,center.Z-half.Z+margin,center.Z+half.Z-margin)
                if not ownSide(Vector3.new(point.X,point.Y,z))then z=S.Net.Position.Z-sign*margin end
                return Vector3.new(math.clamp(point.X,center.X-half.X+margin,center.X+half.X-margin),point.Y,z)
            end
        end
        return Vector3.new(center.X,origin.Y,S.Net.Position.Z-sign*7)
    end
    local candidates={}
    local xs=C.AimPlacement=="Left"and {-.65}or C.AimPlacement=="Right"and {.65}or {-.65,0,.65}
    local zs=C.AimPlacement=="Deep"and {.78}or C.AimPlacement=="Short"and {.25}or {.35,.72}
    for _,x in ipairs(xs)do for _,z in ipairs(zs)do
        local margin=math.clamp(C.ShotMargin,2,10)+Native.Physics.getBallRadius()
        local px=math.clamp(center.X+half.X*x*(-sign),center.X-half.X+margin,center.X+half.X-margin)
        local pz=S.Net.Position.Z+sign*math.clamp(half.Z*z,margin,half.Z-margin)
        local point=Vector3.new(px,center.Y,pz)
        local score=60
        for _,peer in ipairs(S.Peers or {})do
            if peer.Team~=player.Team and peer.Root.Parent then
                local r=peer.Root
                score=math.min(score,flat(r.Position+flat(r.AssemblyLinearVelocity)*.25-point).Magnitude)
            end
        end
        score-=flat(point-origin).Magnitude*.035
        table.insert(candidates,{P=point,Score=score})
    end end
    table.sort(candidates,function(a,b)return a.Score>b.Score end)
    return candidates[1]and candidates[1].P
end
local function profileKey(move,power,serving)
    local style=Native.State.get(player,Native.State.Id.Gameplay,"Style","Default")
    local multiplier=Native.State.get(player,Native.State.Id.Multiplier,serving and "ServePower"or move.."Power",1)
    local ability=cell("CurrentAbility")or ""
    return tostring(style)..":"..tostring(multiplier)..":"..tostring(ability)..":"..move..":"..tostring(serving==true)..":"..tostring(math.floor(power*20+.5))..":"..tostring(math.floor(C.SpikeTilt*10+.5))
end
local function shotSolution(move,origin,power,serving)
    if not C.KeepShotsIn or not S.Court or not S.Net then return nil,nil end
    local profile=S.LaunchProfiles[profileKey(move,power,serving)]
    if not profile or profile.Count<2 then return nil,nil end
    if math.abs(profile.OriginY-origin.Y)>4 or math.abs(profile.NetDistance-math.abs(origin.Z-S.Net.Position.Z))>12 then return nil,nil end
    local radius=Native.Physics.getBallRadius()
    local floor=S.Court.Position.Y+radius
    local gravity=Native.State.get(RS,Native.State.Id.Modifier,"BallGravity",Native.Game.Physics.Gravity)
    local discriminant=profile.VY*profile.VY+2*gravity*(origin.Y-floor)
    if discriminant<=0 or profile.Speed<.1 then return nil,false end
    local time=(profile.VY+math.sqrt(discriminant))/gravity
    if time<=0 then return nil,false end
    local range=profile.Speed*time
    local half=S.Court.Size*.5
    local margin=math.clamp(C.ShotMargin,2,10)+radius
    local sign=ownSide(S.Net.Position+Vector3.zAxis)and -1 or 1
    local desired=targetPoint(move,origin)
    local best,bestScore
    for i=0,16 do
        local x=S.Court.Position.X-half.X+margin+(half.X*2-margin*2)*i/16
        local dx=x-origin.X
        if math.abs(dx)<range then
            local dz=sign*math.sqrt(range*range-dx*dx)
            local z=origin.Z+dz
            local target=Vector3.new(x,S.Court.Position.Y,z)
            if not ownSide(target)and math.abs(z-S.Court.Position.Z)<=half.Z-margin and math.abs(z-S.Net.Position.Z)>=margin then
                local direction=unit(flat(target-origin))
                local netTime=(S.Net.Position.Z-origin.Z)/(direction.Z*profile.Speed)
                local netHeight=origin.Y+profile.VY*netTime-.5*gravity*netTime*netTime
                if netTime>0 and netTime<time and netHeight>S.Net.Position.Y+S.Net.Size.Y*.5+radius+C.NetClearance then
                    local score=desired and -flat(desired-target).Magnitude or 0
                    for _,peer in ipairs(S.Peers or {})do
                        if peer.Team~=player.Team and peer.Root.Parent then score+=math.min(12,flat(peer.Root.Position-target).Magnitude)*.1 end
                    end
                    if not bestScore or score>bestScore then best=target bestScore=score end
                end
            end
        end
    end
    return best,best~=nil
end
local function jumpProfile()
    local speed=Native.JumpPhysics.LaunchSpeed*Native.State.get(player,Native.State.Id.Multiplier,"JumpPower",1)
    local gravity=math.max(workspace.Gravity,1)
    local standing=Native.Ground.getStandingRootY()or S.Root.Position.Y
    return standing,speed/gravity,speed*speed/(2*gravity)
end
local function spikePlan(prediction)
    if not prediction or not S.Root then return nil end
    local standing,apexTime,height=jumpProfile()
    if expandedReach()then
        local cf,size=geometry("Spike")
        if cf then
            local gravity=math.max(workspace.Gravity,1)
            local launch=apexTime*gravity
            for _,point in ipairs(prediction.Samples)do
                if point.T>=.07 and point.T<=math.min(2*apexTime,1.4)and ownSide(point.P)then
                    local rise=launch*point.T-.5*gravity*point.T*point.T
                    if intersects(point.P,cf+Vector3.yAxis*rise,size,prediction.Radius)then
                        return {P=point.P,T=point.T,Delay=0,Error=0,Distance=flat(point.P-S.Root.Position).Magnitude}
                    end
                end
            end
        end
    end
    local desired=standing+height+C.SpikeHeight
    local best
    for _,point in ipairs(prediction.Samples)do
        if point.T>=math.max(.12,apexTime-.08)and point.T<apexTime+1.5 and point.V.Y<=4
            and ownSide(point.P)and math.abs(point.P.Y-desired)<=math.max(.5,C.SpikeTolerance*.6)then
            local distance=flat(point.P-S.Root.Position).Magnitude
            if distance<C.PositionRange and(not best or math.abs(point.P.Y-desired)<best.Error)then
                best={P=point.P,T=point.T,Delay=point.T-apexTime,Error=math.abs(point.P.Y-desired),Distance=distance}
            end
        end
    end
    return best
end
local function strongPosition(position,dt)
    if expandedReach()or not C.StrongSpike then return true end
    if not S.Root or not cell("IsJumping")or S.Root.AssemblyLinearVelocity.Y>C.SpikePeakSpeed then return false end
    local time=dt or 0
    local rootY=S.Root.Position.Y+S.Root.AssemblyLinearVelocity.Y*time-.5*workspace.Gravity*time*time
    local height=position.Y-rootY
    local localPoint=S.Root.CFrame:PointToObjectSpace(position)
    local sweet=math.abs(height-C.SpikeHeight)<=C.SpikeTolerance
    if not expandedTracking()then sweet=sweet and math.abs(localPoint.X)<=2.8 and localPoint.Z>=-C.SpikeReach and localPoint.Z<=.8 end
    local radius=Native.Physics.getBallRadius()
    local clear=not S.Net or position.Y>S.Net.Position.Y+S.Net.Size.Y*.5+radius*.3
    return sweet and clear
end
local function spikeContact(prediction,lead)
    if expandedReach()or not C.StrongSpike then return contact("Spike",prediction,lead)end
    if not S.Root or not cell("IsJumping")or S.Root.AssemblyLinearVelocity.Y>C.SpikePeakSpeed then return false end
    local cf,size=geometry("Spike")
    if not cf then return false end
    for _,point in ipairs(prediction.Samples)do
        if point.T>lead then break end
        local rootY=S.Root.Position.Y+S.Root.AssemblyLinearVelocity.Y*point.T-.5*workspace.Gravity*point.T*point.T
        local shifted=cf+Vector3.yAxis*(rootY-S.Root.Position.Y)
        if strongPosition(point.P,point.T)and intersects(point.P,shifted,size,prediction.Radius)and legal("Spike",point.P)then return true end
    end
    return false
end
local function recoverOrphan(ticket)
    if not ticket or not Native.Orchestrator or not Native.Handlers then return end
    local o=Native.Orchestrator
    if cell("IsBusy")and not o._activeContext and not o._moveLock and not cell("IsDiving")
        and not cell("IsJumping")and not cell("IsServing")and not cell("IsStunned")then o.clearBusyState(nil)end
end
cancelOwned=function(reason)
    local ticket=S.ActionTicket
    if not ticket then return end
    ticket.Cancelled=true
    local o=Native.Orchestrator
    if o and ticket.Context and o._activeContext==ticket.Context then
        local release=o.interrupt()
        if release then release()end
    end
    recoverOrphan(ticket)
    if Native.Handlers and not Native.Handlers.Values.ChargeInput and not(Native.MoveBinding and Native.MoveBinding.AdvancedChargeAction)then Native.Handlers.Cells.Charge(nil)end
    if S.ActionTicket==ticket then S.ActionTicket=nil end
    S.AimDirection=nil S.AimTarget=nil
end
local function actionWatchdog()
    if S.ServePendingUntil and os.clock()>=S.ServePendingUntil then S.ServePendingUntil=nil end
    local ticket=S.ActionTicket
    if not ticket then return end
    if ticket.Move=="Dive"and os.clock()-ticket.Started>.1 and not cell("IsBusy")and not cell("IsDiving")then
        S.ActionTicket=nil S.PostDiveAt=os.clock()return
    end
    if not ticket.Context and Native.Orchestrator._activeContext then
        local context=Native.Orchestrator._activeContext
        if context.Move==ticket.Move then ticket.Context=context end
    end
    if os.clock()>ticket.Deadline then
        cancelOwned("Timeout")
        S.Errors.action="Action timed out: "..ticket.Move
    end
end
local function act(move)
    if not ready()then return false end
    local serving=S.ServePendingUntil and os.clock()<S.ServePendingUntil or false
    local power=move=="Spike"and C.SpikePower or C.ReceivePower
    if move=="Set"or move=="JumpSet"then power=C.SetPower end
    if serving then power=C.ServePower end
    local origin=S.Ball and S.Ball.Ball.Parent and S.Ball.Ball:GetPivot().Position or S.Root.Position
    local safeTarget,safe
    if move=="Spike"or move=="Bump"then safeTarget,safe=shotSolution(move,origin,power/100,serving)end
    S.ShotUnsafe=safe==false
    if safe==false then S.Status="Building play"return false end
    local ticket={Move=move,Power=power,Serve=serving,Started=os.clock(),Deadline=os.clock()+(move=="Dive"and 2.5 or 5)}
    local origin=S.Ball and S.Ball.Ball.Parent and S.Ball.Ball:GetPivot().Position or S.Root.Position
    if move=="Spike"or move=="Set"or move=="JumpSet"or move=="Bump"then ticket.Target=safeTarget or targetPoint(move=="JumpSet"and "Set"or move,origin)end
    S.ActionTicket=ticket S.LastAction=os.clock()S.NextAction=S.LastAction+.15 S.Status=move
    S.Counters.Actions+=1
    task.spawn(function()
        local ok,err=pcall(gameCall,function()
            if ticket.Cancelled or not S.Alive then return end
            if move~="Block"then
                Native.Handlers.Cells.Charge(math.clamp(ticket.Power/100,0,1))
            end
            local result
            if move=="Dive"then result=Native.Controller:Dive(S.DiveDirection and {Target=S.DiveDirection}or nil)
            else result=Native.Controller:DoMove({ActionName=move})end
            ticket.Context=Native.Orchestrator._activeContext
            if type(result)=="table"and type(result.await)=="function"then
                local success,message=result:await()
                if not success then error(tostring(message),0)end
            end
        end)
        if Native.Handlers and not Native.Handlers.Values.ChargeInput and not(Native.MoveBinding and Native.MoveBinding.AdvancedChargeAction)then pcall(gameCall,Native.Handlers.Cells.Charge,nil)end
        if not ok then S.Errors.action=tostring(err)pcall(gameCall,recoverOrphan,ticket)
        else S.Errors.action=nil end
        if move=="Dive"and ok then
            task.delay(Native.Game.Ball.Dive.Duration+.4,function()
                if S.ActionTicket==ticket then pcall(gameCall,recoverOrphan,ticket)S.ActionTicket=nil end
            end)
        elseif S.ActionTicket==ticket then S.ActionTicket=nil end
    end)
    return true
end
local function jump()
    if os.clock()-S.JumpAt<.6 or not ready()or cell("IsJumping")then return end
    S.JumpAt=os.clock()
    if S.Moving then restoreMovement()end
    protect("jump",gameCall,Native.JumpBinding.onJumpRequest,Enum.UserInputState.Begin)
    task.defer(function()if S.Alive then protect("jumpRelease",gameCall,Native.JumpBinding.onJumpRequest,Enum.UserInputState.End)end end)
end
local function serve()
    if not enabled("AutoServe")or not cell("IsServing")or not cell("IsPlaying")then S.ServeStage=0 return false end
    local character=player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health<=0 then return true end
    if not Native.Toss.canToss(Enum.UserInputState.Begin)then return true end
    if cell("IsBusy")or cell("IsStunned")then return true end
    local now=os.clock()
    local settle=blatant("Serve")and .5 or .55+C.Reaction/1000
    if not cell("IsPowerBallVisible")then
        if now-S.ServeAt>settle then
            S.ServeAt=now
            S.Status="Serve | Preparing"
            protect("toss",gameCall,Native.Toss.onTossRequest,Enum.UserInputState.Begin)
        end
        return true
    end
    S.Status="Serve | Timing"
    local power=Native.Components.Power:get()
    local required=C.PerfectServe and .98 or C.ServePower/100
    if type(power)=="number"and power>=required and now-S.ServeAt>settle then
        S.ServeAt=now
        S.Status="Serve | Tossing"
        S.ServePendingUntil=now+5
        protect("serve",gameCall,Native.Toss.onTossRequest,Enum.UserInputState.Begin)
    end
    return true
end
local function clampCourt(point)
    if not S.Court or not S.Net then return point end
    local half=S.Court.Size*.5
    local side=ownSide(S.Net.Position+Vector3.zAxis)and 1 or -1
    local z0=S.Net.Position.Z+side*2.5
    local z1=S.Court.Position.Z+side*(half.Z-3)
    return Vector3.new(math.clamp(point.X,S.Court.Position.X-half.X+3,S.Court.Position.X+half.X-3),S.Root.Position.Y,
        math.clamp(point.Z,math.min(z0,z1),math.max(z0,z1)))
end
local function interceptSpot(prediction)
    if not prediction then return nil end
    local move=C.AutoPlay and C.PlayRole=="Setter"and "Set"or "Bump"
    local cf,size=geometry(move)
    if not cf then return nil end
    local speed=S.Root.Parent.Humanoid.WalkSpeed
    local reaction=blatant("Position")and .02 or C.Reaction/1000
    for _,point in ipairs(prediction.Samples)do
        if point.T>reaction+.06 and ownSide(point.P)and math.abs(point.P.Y-cf.Position.Y)<size.Y*.5+prediction.Radius then
            local delta=flat(point.P-cf.Position)
            if delta.Magnitude<=math.max(0,point.T-reaction)*speed+math.min(size.X,size.Z)*.4 then
                return Vector3.new(point.P.X,S.Root.Position.Y,point.P.Z),point.T
            end
        end
    end
    return prediction.Landing
end
local function manualInput()
    if not C.ManualOverride then return false end
    if Native.Controls then
        local ok,move=pcall(Native.Controls.GetMoveVector,Native.Controls)
        if ok and move.Magnitude>.15 then return true end
    end
    return Input:IsKeyDown(Enum.KeyCode.W)or Input:IsKeyDown(Enum.KeyCode.A)or Input:IsKeyDown(Enum.KeyCode.S)or Input:IsKeyDown(Enum.KeyCode.D)
end
local function position(prediction)
    if not(C.AutoPosition or C.AutoPlay)or not canMove()or cell("IsBusy")or cell("IsServing")or cell("IsJumping")or manualInput()then restoreMovement()return end
    local planned=(C.AutoPlay or C.AutoSpike)and C.AutoJump and spikePlan(prediction)
    local target=planned and planned.P or interceptSpot(prediction)
    if target and(not ownSide(target)or(C.IgnoreOut and prediction.Landing and not prediction.InCourt))then target=nil end
    if target and C.ClosestOnly and not closest(target)then target=nil end
    if target and flat(target-S.Root.Position).Magnitude>C.PositionRange then target=nil end
    if not target and C.AutoPlay and S.Net and S.Court and prediction then
        local side=ownSide(S.Net.Position+Vector3.zAxis)and 1 or -1
        local depth=C.PlayRole=="Attacker"and 9 or C.PlayRole=="Setter"and 12 or C.CoverDepth
        local ball=prediction.Samples[1].P
        local x=S.Spot and S.Spot.X or S.Root.Position.X
        if not ownSide(ball)then x=x*.6+ball.X*.4 end
        target=Vector3.new(x,S.Root.Position.Y,S.Net.Position.Z+side*depth)
    end
    target=target or(C.ReturnToSpot and S.Spot)
    if not target then restoreMovement()return end
    target=clampCourt(target)
    local separation=Vector3.zero
    for _,peer in ipairs(S.Peers or {})do
        if peer.Team==player.Team and peer.Root.Parent then
            local delta=flat(S.Root.Position-peer.Root.Position)
            if delta.Magnitude>.1 and delta.Magnitude<C.TeamSpacing then separation+=delta.Unit*(C.TeamSpacing-delta.Magnitude)*.5 end
        end
    end
    target=clampCourt(target+separation)
    if not S.MoveGoal or flat(target-S.MoveGoal).Magnitude>C.ReplanThreshold then S.MoveGoal=target end
    S.CoverTarget=S.MoveGoal
    S.Moving=true
end
local function drive(dt)
    if not S.Root or not S.Root.Parent then return end
    if not S.Moving or not S.MoveGoal then return end
    if not canMove()or cell("IsBusy")or cell("IsDiving")or cell("IsJumping")or manualInput()
        or Input:GetFocusedTextBox()or(C.PauseMenu and UI and UI.Window.IsOpen)then restoreMovement()return end
    local h=S.Root.Parent:FindFirstChildOfClass("Humanoid")
    if not h then return end
    local target=S.MoveGoal
    S.SmoothedGoal=S.SmoothedGoal and S.SmoothedGoal:Lerp(target,1-math.exp(-C.TargetSmoothing*dt))or target
    local delta=flat(S.SmoothedGoal-S.Root.Position)
    local wanted=delta.Magnitude>C.ArrivalRadius and unit(delta)*math.clamp((delta.Magnitude-C.ArrivalRadius)/2,0,1)or Vector3.zero
    S.MoveDirection=(S.MoveDirection or Vector3.zero):Lerp(wanted,1-math.exp(-C.MoveSmoothing*dt))
    if wanted.Magnitude==0 and S.MoveDirection.Magnitude<.025 then S.MoveDirection=Vector3.zero end
    if blatant("Position")and C.MovementBoost then
        if S.SpeedHumanoid~=h or not S.SpeedApplied then S.SpeedBase=h.WalkSpeed S.SpeedHumanoid=h end
        S.SpeedApplied=S.SpeedBase*math.clamp(C.MoveMultiplier,1,1.5)
        h.WalkSpeed=S.SpeedApplied
    else restoreSpeed()end
    S.Counters.DriveFrames+=1
    h:Move(S.MoveDirection,false)
end
local function chooseGroundAction(prediction)
    if not C.AutoPlay then
        if C.GroundPriority=="Set"and enabled("AutoSet")then return "Set"end
        if C.GroundPriority=="Receive"and enabled("AutoReceive")then return "Bump"end
        if enabled("AutoSet")and not enabled("AutoReceive")then return "Set"end
        local friendly=player.Team and RS:GetAttribute("LastHitTeam")==player.Team.Name
        return friendly and enabled("AutoSet")and "Set"or "Bump"
    end
    if not enabled("AutoSet")then return "Bump"end
    if C.PlayRole=="Defender"then return "Bump"end
    if C.PlayRole=="Setter"then return "Set"end
    local teammate=false
    for _,peer in ipairs(S.Peers or {})do
        if peer.Team==player.Team and peer.Root.Parent and flat(peer.Root.Position-S.Root.Position).Magnitude>5
            and S.Net and math.abs(peer.Root.Position.Z-S.Net.Position.Z)<18 then teammate=true break end
    end
    return teammate and "Set"or "Bump"
end
local function scheduler(prediction)
    if manualActionHeld()then S.AimDirection=nil S.AimTarget=nil return end
    if serve()then restoreMovement()return end
    if not prediction or not ready()then if not canMove()then restoreMovement()end return end
    local samples=prediction.Samples
    local ballPosition=samples[1].P
    local pingLead=math.min(S.Ping,.14)
    S.AimDirection=nil S.AimTarget=nil
    if C.VisibleAim and (enabled("AutoSpike")or enabled("AutoSet")or enabled("AutoReceive"))and flat(ballPosition-S.Root.Position).Magnitude<16
        and not(blatant("Attack")and C.SilentAim)then
        local move=cell("IsJumping")and "Spike"or chooseGroundAction(prediction)
        if move=="Spike"or move=="Set"or move=="Bump"then
            S.AimTarget=targetPoint(move,ballPosition)
            if S.AimTarget then S.AimDirection=unit(flat(S.AimTarget-ballPosition))end
        end
    end
    if enabled("AutoServe")and S.ServePendingUntil and os.clock()<S.ServePendingUntil then
        if C.ServeHit=="Jump spike"and C.AutoJump then
            if cell("IsJumping")then
                if spikeContact(prediction,.1+pingLead)then act("Spike")end
            else
                local planned=spikePlan(prediction)
                if planned and planned.Delay<=.1+pingLead and planned.Distance<=effectiveSpikeReach() then jump()end
            end
        else
            if contact("Bump",prediction,.09+pingLead)then act("Bump")end
        end
        return
    end
    if not reactionReady()and not blatant("Receive")then return end
    if C.ClosestOnly and C.AutoPlay and ownSide(ballPosition)and not closest(ballPosition)then return end
    if cell("IsJumping")then
        if enabled("AutoBlock")and S.Net and math.abs(S.Root.Position.Z-S.Net.Position.Z)<C.BlockRange and contact("Block",prediction,.12+pingLead)then act("Block")return end
        if enabled("AutoSpike")and spikeContact(prediction,.1+pingLead)then if act("Spike")then return end end
        local setter=C.AutoPlay and C.PlayRole=="Setter"or not enabled("AutoSpike")or S.ShotUnsafe
        if C.AutoJumpSet and enabled("AutoSet")and setter and contact("JumpSet",prediction,.1+pingLead)then act("JumpSet")return end
        return
    end
    if enabled("AutoBlock")and S.Net and not RS:GetAttribute("ServedByTeam")and math.abs(S.Root.Position.Z-S.Net.Position.Z)<C.BlockRange then
        local velocity=samples[1].V
        local inbound=(ballPosition.Z-S.Root.Position.Z)*velocity.Z<0
        local window=blatant("Block")and 15 or 10
        if math.abs(ballPosition.Z-S.Net.Position.Z)<window and inbound and not ownSide(ballPosition)
            and ballPosition.Y>S.Root.Position.Y+2 and flat(ballPosition-S.Root.Position).Magnitude<window then jump()return end
    end
    if C.AutoJumpSet and enabled("AutoSet")and not enabled("AutoSpike")and C.AutoJump and ownSide(ballPosition)and legal("JumpSet",ballPosition)then
        local delta=ballPosition-S.Root.Position
        if flat(delta).Magnitude<C.JumpRange and delta.Y>6 and delta.Y<C.JumpHeightLimit and samples[1].V.Y<6 then jump()return end
    end
    if enabled("AutoSpike")and C.AutoJump and not RS:GetAttribute("ServedByTeam")then
        local planned=spikePlan(prediction)
        if planned and planned.Delay<=.1+pingLead and planned.Distance<=effectiveSpikeReach() and legal("Spike",planned.P)then
            if not C.AutoPlay or C.PlayRole~="Defender"then jump()return end
        end
    end
    if C.IgnoreOut and prediction.Landing and not prediction.InCourt then S.Status="Out ball"return end
    local lead=C.ReceiveLead/1000+pingLead
    if not blatant("Receive")then lead=math.min(lead,.15)end
    local move=chooseGroundAction(prediction)
    if (enabled("AutoSet")or enabled("AutoReceive"))and contact(move,prediction,lead)then act(move)return end
    if move=="Set"and enabled("AutoReceive")and contact("Bump",prediction,lead)then act("Bump")return end
    if enabled("AutoDive")and prediction.Landing and prediction.Time and prediction.Time<.9
        and ownSide(prediction.Landing)and legal("Dive",ballPosition)then
        local cf,size=geometry("Dive")
        if cf then
            local duration=Native.Game.Ball.Dive.Duration*.9
            for _,point in ipairs(samples)do
                local t=point.T-math.min(pingLead,.08)
                if t>.06 and t<math.min(.8,C.DiveLead/1000+.5)and math.abs(point.P.Y-cf.Position.Y)<size.Y*.5+prediction.Radius then
                    local delta=flat(point.P-cf.Position)
                    local distance=delta.Magnitude
                    if distance>4 and distance<C.DiveRange and(not C.AutoPlay or not C.ClosestOnly or closest(point.P))then
                        local required=math.max(0,distance-math.min(size.X,size.Z)*.3)
                        local integral=t-.495*t*t/duration
                        local limit=blatant("Dive")and C.DiveStrength or 1
                        local multiplier=math.clamp(required/(36*integral),.2,limit)
                        local travel=36*multiplier*integral
                        if intersects(point.P,cf+unit(delta)*travel,size,prediction.Radius)then
                            S.DiveDirection=unit(delta)*(7*multiplier)
                            act("Dive")return
                        end
                    end
                end
            end
        end
    end
    if C.AutoAbility and ownSide(ballPosition)and flat(ballPosition-S.Root.Position).Magnitude<C.AbilityRange
        and os.clock()-(S.AbilityAt or 0)>1 then
        local allowed=Native.AbilityBinding.canUseAbility(Enum.UserInputState.Begin)
        if allowed then S.AbilityAt=os.clock()protect("ability",gameCall,Native.AbilityBinding.onAbilityRequest,Enum.UserInputState.Begin)end
    end
end

local function newPart(name,parent)
    local part=Instance.new("Part")
    part.Name=name part.Anchored=true part.CanCollide=false part.CanTouch=false part.CanQuery=false
    part.CastShadow=false part.Material=Enum.Material.Neon part.Parent=parent
    return part
end
local Visual={Lines={},Players={},Hidden={},Skin=nil,SkinName=nil,SkinObject=nil}
local function clearSkin()
    if Visual.Skin then Visual.Skin:Destroy()Visual.Skin=nil end
    Visual.SkinObject=nil Visual.SkinName=nil
    for part,value in pairs(Visual.Hidden)do if part.Parent then part.LocalTransparencyModifier=value end end
    table.clear(Visual.Hidden)
end
local function initializeVisuals()
    local folder=Instance.new("Folder")folder.Name="AxisVolleyballVisuals"folder.Parent=workspace.CurrentCamera
    S.VisualFolder=folder
    local spot=newPart("Landing",folder)
    spot.Shape=Enum.PartType.Cylinder spot.Size=Vector3.new(.06,C.LandingSize,C.LandingSize)spot.Transparency=1
    Visual.Spot=spot
    local gui=Instance.new("BillboardGui")gui.Name="Prediction"gui.Adornee=spot gui.Size=UDim2.fromOffset(180,35)
    gui.StudsOffsetWorldSpace=Vector3.new(0,2,0)gui.AlwaysOnTop=true gui.Enabled=false gui.Parent=spot
    local text=Instance.new("TextLabel")text.Size=UDim2.fromScale(1,1)text.BackgroundTransparency=1
    text.Font=Enum.Font.GothamMedium text.TextSize=12 text.TextColor3=C.BallColor text.TextStrokeTransparency=.4 text.Parent=gui
    Visual.Text=text Visual.Gui=gui
    local function marker(name)
        local part=newPart(name,folder)part.Shape=Enum.PartType.Cylinder part.Size=Vector3.new(.06,2.4,2.4)part.Transparency=1 return part
    end
    Visual.Aim=marker("Aim") Visual.Cover=marker("Cover")
    Visual.Contact=newPart("Contact",folder)Visual.Contact.Transparency=1
    local box=Instance.new("SelectionBox")box.Adornee=Visual.Contact box.LineThickness=.035 box.SurfaceTransparency=1 box.Parent=Visual.Contact Visual.ContactOutline=box
    local overlay=Instance.new("ScreenGui")overlay.Name="AxisVolleyOverlay"overlay.IgnoreGuiInset=true overlay.ResetOnSpawn=false overlay.DisplayOrder=20 overlay.Parent=player.PlayerGui
    S.Overlay=overlay
    local function create(class,properties,parent)
        local object=Instance.new(class)for key,value in pairs(properties)do object[key]=value end object.Parent=parent return object
    end
    PlayerVisuals=assert(loadstring(Sources.PlayerVisuals,"AxisVolleyVisuals"))()({Config=C,State=S,Overlay=overlay,Create=create,Chams=Sources.Chams})
    table.insert(S.Cleanups,function()if PlayerVisuals then PlayerVisuals.Cleanup()end overlay:Destroy()end)
    for i=1,36 do local part=newPart("Path",folder)part.Transparency=1 Visual.Lines[i]=part end
    local highlight=Instance.new("Highlight")highlight.Name="Ball"highlight.FillTransparency=.85 highlight.OutlineTransparency=0
    highlight.Enabled=false highlight.Parent=folder Visual.Highlight=highlight
    table.insert(S.Cleanups,function()
        clearSkin()
        for _,h in pairs(Visual.Players)do h:Destroy()end
        folder:Destroy()
    end)
end
local function updateSkin(object)
    local name=C.BallSkin
    if not C.LocalBallSkin or name=="Default"or not object or not object.Ball.Parent then
        if Visual.Skin then clearSkin()end
        return
    end
    if Visual.SkinObject~=object or Visual.SkinName~=name then
        clearSkin()
        local template=Native.SkinFolder:FindFirstChild(name)
        if not template or not template:IsA("Model")then return end
        local model=template:Clone()
        for _,item in ipairs(model:GetDescendants())do
            if item:IsA("LuaSourceContainer")or item:IsA("Constraint")or item:IsA("BodyMover")or item:IsA("Humanoid")then item:Destroy()
            elseif item:IsA("BasePart")then item.Anchored=true item.CanCollide=false item.CanTouch=false item.CanQuery=false item.Massless=true item.CastShadow=false
            elseif item:IsA("Sound")then item:Destroy()end
        end
        if not model:FindFirstChildWhichIsA("BasePart",true)then model:Destroy()return end
        model.Name="AxisBallPreview"model.Parent=S.VisualFolder
        model:ScaleTo(model:GetScale()*Native.State.get(RS,Native.State.Id.Modifier,"BallSizeMultiplier",1))
        Visual.Skin=model Visual.SkinObject=object Visual.SkinName=name
        for _,part in ipairs(object.Ball:GetDescendants())do
            if part:IsA("BasePart")then Visual.Hidden[part]=part.LocalTransparencyModifier part.LocalTransparencyModifier=1 end
        end
    end
    if Visual.Skin then Visual.Skin:PivotTo(object.Ball:GetPivot())end
end
local function updatePlayers()
    if PlayerVisuals and S.Root and workspace.CurrentCamera then PlayerVisuals.Render(workspace.CurrentCamera,S.Root.Position)end
end
local function drawPrediction(prediction)
    local shown=C.LandingSpot and prediction and prediction.Landing
    Visual.Spot.Transparency=shown and 1-C.LandingOpacity or 1
    Visual.Spot.Size=Vector3.new(.06,C.LandingSize,C.LandingSize)
    if shown then
        Visual.Spot.CFrame=CFrame.new(prediction.Landing+Vector3.yAxis*.08)*CFrame.Angles(0,0,math.pi/2)
        Visual.Spot.Color=prediction.InCourt and C.BallColor or Color3.fromRGB(255,95,95)
    end
    Visual.Gui.Enabled=not not(shown and C.PredictionText)
    if Visual.Gui.Enabled then
        Visual.Text.Text=string.format("%s | %.2fs",prediction.InCourt and "IN"or "OUT",prediction.Time)
        Visual.Text.TextColor3=Visual.Spot.Color
    end
    local samples=prediction and prediction.Samples
    local amount=C.BallPath and samples and math.min(#samples-1,#Visual.Lines)or 0
    for i,line in ipairs(Visual.Lines)do
        if i<=amount then
            local a=samples[1+math.floor((i-1)*(#samples-1)/amount)].P
            local b=samples[math.min(#samples,1+math.floor(i*(#samples-1)/amount))].P
            local distance=(a-b).Magnitude
            if distance>.01 then
                line.Size=Vector3.new(C.PathThickness,C.PathThickness,distance)
                line.CFrame=CFrame.lookAt((a+b)*.5,b)
                line.Color=C.PathColor line.Transparency=1-C.PathOpacity
            else line.Transparency=1 end
        else line.Transparency=1 end
    end
    for _,entry in ipairs({{Visual.Aim,C.AimMarker,S.AimTarget},{Visual.Cover,C.CoverMarker,S.CoverTarget}})do
        local part,on,point=entry[1],entry[2],entry[3]
        part.Transparency=on and point and .35 or 1
        if on and point then
            local floor=Native.Physics.calculateFloorHeight(point+Vector3.yAxis*3,true)
            if floor then part.CFrame=CFrame.new(point.X,floor+.12,point.Z)*CFrame.Angles(0,0,math.pi/2)part.Color=C.MarkerColor end
        end
    end
    Visual.ContactOutline.Visible=false
    if C.ContactBox and S.Root and S.Ready then
        local cf,size=geometry(cell("IsJumping")and "Spike"or "Bump")
        if cf then Visual.Contact.CFrame=cf Visual.Contact.Size=size Visual.ContactOutline.Color3=C.MarkerColor Visual.ContactOutline.Visible=true end
    end
    local ball=S.Ball and S.Ball.Ball
    Visual.Highlight.Enabled=not not(C.BallHighlight and ball and ball.Parent)
    Visual.Highlight.Adornee=ball Visual.Highlight.FillColor=C.BallColor Visual.Highlight.OutlineColor=C.BallColor
    if not Visual.Info then
        local info=Instance.new("BillboardGui")info.Size=UDim2.fromOffset(180,35)info.AlwaysOnTop=true info.StudsOffsetWorldSpace=Vector3.new(0,2.5,0)info.Parent=S.VisualFolder
        local label=Instance.new("TextLabel")label.BackgroundTransparency=1 label.Size=UDim2.fromScale(1,1)label.Font=Enum.Font.GothamMedium label.TextSize=12 label.TextStrokeTransparency=.3 label.Parent=info
        Visual.Info=info Visual.InfoText=label
    end
    Visual.Info.Enabled=not not(C.BallInfo and ball and ball.Parent and S.Root)
    if Visual.Info.Enabled then
        Visual.Info.Adornee=ball.PrimaryPart Visual.InfoText.TextColor3=C.BallColor
        Visual.InfoText.Text=string.format("%.0f studs/s | %.0f studs",S.Ball.Velocity.Magnitude,(ball:GetPivot().Position-S.Root.Position).Magnitude)
    end
end

local World={Saved={},Applied={},Camera=nil,FOV=nil}
local Lighting=game:GetService("Lighting")
local function lightingProperty(key,value,enabled)
    if enabled then
        if World.Saved[key]==nil then World.Saved[key]=Lighting[key]end
        Lighting[key]=value World.Applied[key]=value
    elseif World.Saved[key]~=nil then
        if Lighting[key]==World.Applied[key]then Lighting[key]=World.Saved[key]end
        World.Saved[key]=nil World.Applied[key]=nil
    end
end
local function worldStep()
    lightingProperty("Brightness",C.Brightness,C.CustomLighting)
    lightingProperty("ClockTime",C.ClockTime,C.CustomLighting)
    lightingProperty("FogEnd",100000,C.RemoveFog)
    local camera=workspace.CurrentCamera
    if World.Camera and (World.Camera~=camera or not C.CustomFOV)then
        if World.Camera.Parent and World.Camera.FieldOfView==World.LastFOV then World.Camera.FieldOfView=World.FOV end
        World.Camera=nil World.FOV=nil
    end
    if camera and C.CustomFOV then
        if World.Camera~=camera then World.Camera=camera World.FOV=camera.FieldOfView end
        camera.FieldOfView=C.FieldOfView World.LastFOV=C.FieldOfView
    end
end
table.insert(S.Cleanups,function()
    for key,value in pairs(World.Saved)do if Lighting[key]==World.Applied[key]then Lighting[key]=value end end
    if World.Camera and World.Camera.Parent and World.Camera.FieldOfView==World.LastFOV then World.Camera.FieldOfView=World.FOV end
end)

local function bootstrap()
    local controllerFolder=RF:WaitForChild("Controllers",15)
    assert(controllerFolder,"Game controllers are unavailable")
    local gameModule=controllerFolder:WaitForChild("GameController",15)
    assert(gameModule,"Game controller is unavailable")
    Native.Knit=require(RS.Packages.Knit)
    local deadline=os.clock()+25
    repeat
        local ok,controller=pcall(Native.Knit.GetController,"GameController")
        if ok and controller.Loaded then Native.Controller=controller break end
        task.wait(.25)
    until not S.Alive or os.clock()>deadline
    if not S.Alive then return false end
    assert(Native.Controller,"Game controller did not finish loading")
    Native.Handlers=require(gameModule.Handlers)
    Native.Components=require(gameModule.Components)
    Native.JumpBinding=require(gameModule.Actions.Binding.Registry.Jump)
    Native.JumpPhysics=require(gameModule.Actions.Move.Jump.Physics)
    Native.Ground=require(gameModule.Components.Tutorial.Tools.Ground)
    Native.MoveBinding=require(gameModule.Actions.Binding.Registry.DoMove)
    Native.AbilityBinding=require(gameModule.Actions.Binding.Registry.Ability)
    pcall(function()Native.Controls=require(player.PlayerScripts.PlayerModule):GetControls()end)
    Native.Toss=require(gameModule.Actions.Binding.Registry.Toss)
    local move=gameModule.Actions.Move.DoMove
    Native.Orchestrator=require(move.Orchestrator)
    Native.MoveGame=require(move.Game)
    Native.StyleSpecial=require(move.StyleSpecial)
    Native.ClientHitbox=require(move.ClientHitbox)
    Native.Physics=require(RS.Common.Physics)
    Native.ServeRules=require(RS.Common.ServeRules)
    Native.State=require(RS.Common.State)
    Native.Game=require(RS.Configuration.Game)
    Native.Gamemode=require(RS.Configuration.Gamemode)
    Native.Hitbox=require(RS.Tools.Hitbox)
    Native.TiltJoint=require(RS.Tools.TiltJoint)
    Native.Balls=Native.Knit.GetController("BallController")
    Native.BallService=Native.Knit.GetService("BallService")
    S.CastParams=RaycastParams.new()
    S.CastParams.FilterType=Enum.RaycastFilterType.Exclude
    if not S.Alive then return false end
    local create=Native.ClientHitbox.new
    local wrappedCreate
    wrappedCreate=function(data)
        if S.Alive and blatant("Attack")and C.HitboxExpander and data.MovementName=="Spike"then
            data=table.clone(data)
            local multiplier=math.clamp(C.HitboxSize,1,2)
            data.HitboxSize=(data.HitboxSize or data.Hitbox.Size)*multiplier
            if data.Hitbox.Custom and data.Hitbox.Custom.AdjustBoundsLocal then
                data.Hitbox=table.clone(data.Hitbox)
                data.Hitbox.Custom=table.clone(data.Hitbox.Custom)
                local adjust=data.Hitbox.Custom.AdjustBoundsLocal
                data.Hitbox.Custom.AdjustBoundsLocal=function(offset,size)
                    local cf,base=adjust(offset,size/multiplier)
                    return cf,base*multiplier
                end
            end
        end
        local hitbox=create(data)
        local ticket=S.ActionTicket
        local spike=data.MovementName=="Spike"
        local guardStrong=spike and C.StrongSpike and not expandedReach()
        local guardArea=C.KeepShotsIn and(spike or data.MovementName=="Bump")
        if ticket and ticket.Move==data.MovementName and(guardStrong or guardArea)and type(hitbox.tryCollidingWithBall)=="function"then
            local collide=hitbox.tryCollidingWithBall
            hitbox.tryCollidingWithBall=function()
                local ball=collide()
                if ball then
                    local position=ball:GetPivot().Position
                    if guardStrong and not strongPosition(position,0)then return nil end
                    if guardArea then
                        local target,safe=shotSolution(ticket.Move,position,ticket.Power/100,ticket.Serve)
                        if safe==false then S.ShotUnsafe=true return nil end
                        if target then ticket.Target=target end
                    end
                end
                return ball
            end
        end
        return hitbox
    end
    Native.ClientHitbox.new=wrappedCreate
    table.insert(S.Cleanups,function()if Native.ClientHitbox.new==wrappedCreate then Native.ClientHitbox.new=create end end)
    local interact=Native.BallService.Interact
    local wrappedInteract
    wrappedInteract=function(self,data,...)
        if S.Alive and S.Root and S.Root.Parent and type(data)=="table"then
            local move=data.Move
            S.Counters.Contacts+=1
            S.ServePendingUntil=nil
            local ticket=S.ActionTicket
            local automatic=ticket and ticket.Move==move and not ticket.Cancelled
            local aimed=automatic or blatant("Attack")and C.SilentAim and move=="Spike"
            if aimed and(move=="Spike"or move=="Bump"or move=="Set"or move=="JumpSet")then
                local origin=S.Ball and S.Ball.Ball.Parent and S.Ball.Ball:GetPivot().Position or S.Root.Position
                local target=ticket and ticket.Target or targetPoint(move=="JumpSet"and "Set"or move,origin)
                if target then
                    local direction=unit(flat(target-origin))
                    if direction.Magnitude>.01 then
                        data=table.clone(data)
                        data.LookVector=direction
                        if move=="Spike"then data.TiltDirection=Vector3.yAxis+direction*math.clamp(C.SpikeTilt,0,1)
                        elseif move=="JumpSet"then data.TiltDirection=Vector3.yAxis+direction end
                    end
                end
            end
            local charge=type(data.Charge)=="number"and data.Charge or 0
            S.LastContact={Move=move,Charge=charge,Look=data.LookVector,Tilt=data.TiltDirection,Automatic=not not automatic,At=os.clock(),
                RelativeHeight=S.Ball and S.Ball.Ball:GetPivot().Y-S.Root.Position.Y,RootVerticalSpeed=S.Root.AssemblyLinearVelocity.Y}
            if move=="Spike"or move=="Bump"then
                local ball=Native.Balls.ActiveBalls[data.BallId]
                local tilt=typeof(data.TiltDirection)=="Vector3"and flat(data.TiltDirection).Magnitude or 0
                if ball and(move~="Spike"or math.abs(tilt-C.SpikeTilt)<.15)then
                    local position=ball.Ball:GetPivot().Position
                    local serving=ticket and ticket.Serve==true or false
                    S.PendingLaunch={Id=data.BallId,At=os.clock(),Timestamp=data.Timestamp or workspace:GetServerTimeNow(),
                        Before=ball.Velocity,Look=data.LookVector,Origin=position,Key=profileKey(move,charge,serving)}
                end
            end


        end
        return interact(self,data,...)
    end
    Native.BallService.Interact=wrappedInteract
    table.insert(S.Cleanups,function()if Native.BallService.Interact==wrappedInteract then Native.BallService.Interact=interact end end)
    connect(Native.BallService.Effects,function(data)
        if data.Character==player.Character then
            S.LastFeedback={Effect=data.Effect,At=os.clock()}
            if data.Effect=="WeakHit"and S.PendingLaunch and os.clock()-S.PendingLaunch.At<.7 then S.PendingLaunch.Weak=true
                if S.PendingLaunch.Committed and S.LaunchProfiles[S.PendingLaunch.Key]==S.PendingLaunch.Committed then S.LaunchProfiles[S.PendingLaunch.Key]=nil end
            end
        end
    end)
    connect(Native.Balls.Streamed,function(data)
        local pending=S.PendingLaunch
        if not pending or pending.Sampled or pending.Weak or data.ID~=pending.Id or os.clock()-pending.At>.6 then return end
        local velocity=data.velocity
        if typeof(pending.Look)~="Vector3"or typeof(pending.Before)~="Vector3"then return end
        if typeof(velocity)~="Vector3"or flat(velocity).Magnitude<1 or flat(pending.Look).Magnitude<.01 then return end
        local direction=unit(flat(velocity))
        if direction:Dot(unit(flat(pending.Look)))<.6 or(velocity-pending.Before).Magnitude<6 then return end
        local position=data.cframe.Position
        if S.Court and position.Y<S.Court.Position.Y+Native.Physics.getBallRadius()*2 then return end
        pending.Sampled=true
        local gravity=Native.State.get(RS,Native.State.Id.Modifier,"BallGravity",Native.Game.Physics.Gravity)
        local age=math.clamp(workspace:GetServerTimeNow()-pending.Timestamp,0,.25)
        local sample={Speed=flat(velocity).Magnitude,VY=velocity.Y+gravity*age,OriginY=pending.Origin.Y,
            NetDistance=S.Net and math.abs(pending.Origin.Z-S.Net.Position.Z)or 0,Count=1}
        task.delay(.2,function()
            if not S.Alive or pending.Weak then return end
            local old=S.LaunchProfiles[pending.Key]
            if old and math.abs(old.Speed-sample.Speed)<old.Speed*.25 and math.abs(old.VY-sample.VY)<8 then
                local weight=1/math.min(old.Count+1,5)
                for _,key in ipairs({"Speed","VY","OriginY","NetDistance"})do sample[key]=old[key]+(sample[key]-old[key])*weight end
                sample.Count=old.Count+1
            end
            S.LaunchProfiles[pending.Key]=sample pending.Committed=sample
        end)
    end)
    Native.ServeMeter=require(RF.UI.Screens.Game.Wiring)._Power
    if Native.ServeMeter then
        connect(Native.ServeMeter.Changed,function(value)
            if S.Alive and S.Ready and C.PerfectServe and value>=.98 and enabled("AutoServe")and cell("IsServing")and cell("IsPowerBallVisible")
                and not manualActionHeld()and not Input:GetFocusedTextBox()and not UI.Library.BindModal and not(C.PauseMenu and UI.Window.IsOpen)then
                protect("serveTiming",gameCall,serve)
            end
        end)
    end
    S.Ready=true S.Status="Ready"
    return true
end
local function set(key,value)
    C[key]=value
    if key=="AutoPlay"or key=="AutoSpike"or key=="AutoSet"then S.AimDirection=nil S.AimTarget=nil end
    if key=="TeamCheck"then C.ShowTeammates=not value elseif key=="ShowTeammates"then C.TeamCheck=not value end
    if key=="AutoPosition"or key=="AutoPlay"then
        restoreMovement()
        if not value then protect("cancel",gameCall,cancelOwned,"Disabled")end
        local r=root()
        if value and r then S.Spot=r.Position S.ReactAt=os.clock()+C.Reaction/1000 end
    elseif key:sub(1,4)=="Auto"and value==false then
        protect("cancel",gameCall,cancelOwned,"Disabled")
    elseif key=="CustomModel"or key=="ModelPreset"then
        if Appearance then Appearance.Refresh()end
    elseif key=="BallSkin"or key=="LocalBallSkin"then clearSkin()end
end
local context={Config=C,State=S,Connect=connect,Set=set,Unload=unload,Skins={"Default"},SaveSpot=function()
    local r=root()if r then S.Spot=r.Position end
end}
Native.SkinFolder=RS:FindFirstChild("Assets")and RS.Assets:FindFirstChild("Ball")
if Native.SkinFolder then
    for _,model in ipairs(Native.SkinFolder:GetChildren())do if model:IsA("Model")then table.insert(context.Skins,model.Name)end end
    table.sort(context.Skins)
end
local ok,result=pcall(function()
    UI=assert(loadstring(Sources.UI,"AxisVolleyUI"))()(context)
    UI.Library:StartAutosave()
    if previousConfig then
        if previousConfig.HitboxPriority=="Reach"then previousConfig.HitboxPriority="Smart"previousConfig.StrongSpike=true end
        for key,value in pairs(previousConfig)do
            if C[key]~=nil then
                local control=UI.Controls[key]
                if control then control:Set(value)else C[key]=value end
            end
        end
        env.AxisVolleyRecoveryConfig=nil
    end
    initializeVisuals()
    Appearance=assert(loadstring(Sources.Appearance,"AxisVolleyAppearance"))()(context)
end)
if not ok then S.Errors.startup=tostring(result)unload()error("Axis Volleyball: "..tostring(result),0)end
S.Set=function(key,value)
    local control=UI.Controls[key]
    if control then control:Set(value)else set(key,value)end
end
S.Window=UI.Window
connect(player.CharacterRemoving,function()restoreMovement()S.Spot=nil S.Root=nil S.Ball=nil S.Prediction=nil end)
connect(player.CharacterAdded,function()S.Spot=nil S.NextAction=os.clock()+1 end)
Run:BindToRenderStep("AxisVolleyDrive",Enum.RenderPriority.Input.Value+1,function(dt)
    if not S.Alive or not S.Ready then return end
    protect("movement",drive,math.min(dt,.1))
    if C.VisibleAim and(C.AutoPlay or C.AutoSpike or C.AutoSet or C.AutoReceive)and S.AimDirection and S.Root and S.Root.Parent and canMove()and not cell("IsDiving")
        and not Input:GetFocusedTextBox()and not manualInput()then
        protect("aim",function()
            local p=S.Root.Position
            local goal=CFrame.lookAt(p,p+S.AimDirection)
            S.Root.CFrame=S.Root.CFrame:Lerp(goal,1-math.exp(-C.AimTurnSpeed*math.min(dt,.1)))
        end)
    end
end)
table.insert(S.Cleanups,function()Run:UnbindFromRenderStep("AxisVolleyDrive")end)
connect(Run.RenderStepped,function()
    if not S.Alive then return end
    if Appearance then protect("appearanceStep",Appearance.Step)end
    if C.LocalBallSkin then protect("skinStep",updateSkin,S.Ball)end
end)
local elapsed,visualElapsed,playerElapsed=0,0,0
connect(Run.Heartbeat,function(dt)
    if not S.Alive or not S.Ready then return end
    elapsed+=dt visualElapsed+=dt playerElapsed+=dt
    local mobile=Input.TouchEnabled
    local hz=C.Quality=="High"and 30 or C.Quality=="Low"and 15 or mobile and 20 or 30
    if elapsed<1/hz then return end
    elapsed=0
    protect("tick",gameCall,function()
        actionWatchdog()
        worldStep()
        S.Root=root()
        if S.Root and enabled("AutoServe")and cell("IsPlaying")and cell("IsServing")then
            restoreMovement()
            S.AimDirection=nil S.AimTarget=nil
            if not Input:GetFocusedTextBox()and not UI.Library.BindModal and not(C.PauseMenu and UI.Window.IsOpen)and not manualActionHeld()then serve()end
            return
        end
        if not S.Root or not canMove()then
            S.Ball=nil S.Prediction=nil S.AimDirection=nil S.AimTarget=nil S.CoverTarget=nil restoreMovement()drawPrediction(nil)updateSkin(nil)S.Actors={}updatePlayers()S.Status="Waiting for play"return
        end
        if os.clock()-S.CacheAt>.25 then S.CacheAt=os.clock()refreshCache()end
        if not S.Spot then S.Spot=S.Root.Position end
        local object=activeBall()
        S.Ball=object
        local needs=C.AutoPlay or C.AimMarker or C.ContactBox or C.LandingSpot or C.BallPath or C.AutoReceive or C.AutoDive or C.AutoSet or C.AutoSpike or C.AutoBlock or C.AutoPosition or C.AutoServe or C.AutoAbility or C.AutoJumpSet
        S.Prediction=object and needs and predict(object)or nil
        if not object then S.AimDirection=nil S.AimTarget=nil end
        if not Input:GetFocusedTextBox()and not UI.Library.BindModal and not(C.PauseMenu and UI.Window.IsOpen)then
            scheduler(S.Prediction)
            if C.AutoPlay then S.Status=S.Moving and "Auto play | Positioning"or "Auto play | Ready"end
            if not cell("IsServing")then position(S.Prediction)end
        else restoreMovement()end
        if visualElapsed>=1/math.min(mobile and 30 or 60,C.VisualRate)then
            visualElapsed=0 drawPrediction(S.Prediction)
            if not C.LocalBallSkin then updateSkin(nil)end
        end
        if playerElapsed>=1/math.min(mobile and 30 or 60,C.VisualRate)then playerElapsed=0 updatePlayers()end
        if not C.AutoPlay and os.clock()-S.LastAction>1 and not cell("IsServing")then S.Status=object and "Tracking ball"or "Waiting for ball"end
    end)
end)
task.spawn(function()
    local success,message=pcall(gameCall,bootstrap)
    if not success then S.Errors.connection=tostring(message)S.Status="Connection failed"end
end)

