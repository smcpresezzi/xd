if not game:IsLoaded()then game.Loaded:Wait()end
if game.GameId~=7660436108 then return end
local env=getgenv()
if env.AxisAnimeCrusadersX then pcall(env.AxisAnimeCrusadersX.Unload)end
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local framework=RS:WaitForChild("Framework")
local services=framework.client.Services
local function service(name)return require(services:WaitForChild(name))end
local adapter={Collection=service("UnitCollectionServiceClient"),Quests=service("QuestServiceClient"),
    Daily=service("DailyRewardsServiceClient"),Codes=service("CodesServiceClient"),
    Hatch=service("HatchServiceClient"),Lobby=service("LobbyServiceClient"),
    GUI=service("GUIService"),Gold=service("GoldShopServiceClient"),Endpoints=service("EndpointsClient")}
local data={Levels=require(framework.Data.Levels),Units=require(framework.Data.Units),
    Banners=require(framework.Data.Banners),Items=require(framework.Data.Items)}
local function nativeSetting(key)
    local folder=player:FindFirstChild("_settings")
    local value=folder and folder:FindFirstChild(key)
    return value and value.Value==true or false
end
local config={Mode="Story",Stage="",Difficulty="Normal",FriendsOnly=false,
    AutoJoin=false,AutoStart=false,JoinInterval=15,AutoSummon=false,Banner="Selection",SummonAmount="1",
    SummonInterval=4,GemReserve=0,StopRarities={"Mythic","Secret","Exclusive"},
    AutoQuests=false,AutoDaily=false,AutoBattlePass=false,AutoIndex=false,
    ClaimInterval=30,AutoLoadTeam=false,Team="1",Unit="",ShopItem="",AutoBuy=false,
    BuyTen=false,BuyInterval=10,Code="",AntiAFK=false,LoadOnTeleport=true,
    MatchEnd=nativeSetting("auto_next_stage")and "Next stage"or nativeSetting("auto_replay_stage")and "Replay"or "Manual",
    RetryStage=nativeSetting("auto_replay_stage"),AutoWaveSkip=nativeSetting("autoskip_waves"),
    AutoVoteStart=nativeSetting("autostart"),AutoDeploy=false,AutoUpgrade=false,AutoAbilities=false,
    DeploySlots={"1","2","3","4","5","6"},DeployPriority="Slot order",DeployZone="Front",
    UnitSpacing=4,CashReserve=0,MaxPerUnit=10,MaxUpgrade=30,UpgradePriority="Lowest upgrade",
    MatchInterval=1,ShowPaths=false,ShowPlacement=false,PathColor=Color3.fromRGB(65,155,255),PlacementColor=Color3.fromRGB(90,230,140),
    MacroSelected="",MacroName="",MacroBackup="",MacroAutoRun=false,UseSavedPositions=false,PositionFallback=false,
    AutoTargeting=false,AttackPriority="First",AutoSellMatch=false,SellWave=15,SellSlots={},UpgradeReserve=0,UpgradeTiming="Deploy first",
    FarmUpgradeMode="Balanced",FarmStopWave=20,AbilityFromWave=1,AbilityMinEnemies=1,
    AbilitySlots={"1","2","3","4","5","6"},SlotLimit1=20,SlotLimit2=20,SlotLimit3=20,
    SlotLimit4=20,SlotLimit5=20,SlotLimit6=20,FPSLimit=false,FPSCap=120,AutoFeed=false,FeedUnit="",FeedFoods={},FeedLevel=100,FeedBatch=1,AutoCapsules=false,CapsuleItems={},CapsuleBatch="1"}
local state={Alive=true,Ready=false,Connections={},Busy={},Errors={},Next={},Queued=false,
    Summons=0,Owned={},StageMap={},UnitMap={},ShopMap={},LastTeam=nil,Controls={}}
local library,window,nativeUnload,matchController,macroController,nativeSettings,inventoryController
local function connect(signal,callback)
    local c=signal:Connect(callback)state.Connections[#state.Connections+1]=c return c
end
local function inLobby()
    local m=workspace:FindFirstChild("_MAP_CONFIG")
    local v=m and m:FindFirstChild("IsLobby")
    return v and v.Value==true
end
local function collection()return adapter.Collection.session.collection.collection_profile_data end
local function stats()return adapter.Collection.session._stats end
local function invoke(name,...)
    if not state.Alive or not inLobby()then return false,"Unavailable here"end
    return adapter.Endpoints.invoke_server(name,...)
end
local function notify(text)
    if library and state.Alive then library:Notification({Title="Axis",Description=tostring(text),Duration=4})end
end
local function run(name,callback,manual)
    if state.Busy[name]or not state.Alive then return end
    state.Busy[name]=true
    task.spawn(function()
        local ok,result,reason=pcall(callback)
        state.Busy[name]=nil
        if not state.Alive then return end
        state.Errors[name]=not ok and tostring(result)or nil
        if manual then notify(not ok and "Action unavailable"or result==false and tostring(reason or "Not available yet")or "Done")end
    end)
end
local function unload()
    if not state.Alive then return end
    if library then pcall(function()library:FlushAutosave()end)end
    state.Alive=false
    if nativeSettings then nativeSettings.RestoreFPS()end
    if macroController then pcall(macroController.Stop,false)end
    if matchController then matchController.RestoreAbilities()matchController.ClearVisuals()end
    for _,c in state.Connections do c:Disconnect()end
    if nativeUnload then pcall(nativeUnload,library)end
    if env.AxisAnimeCrusadersX and env.AxisAnimeCrusadersX.State==state then env.AxisAnimeCrusadersX=nil end
end
env.AxisAnimeCrusadersX={Config=config,State=state,Adapter=adapter,Unload=unload}
local function set(key,value)
    config[key]=value
    state.Next[key]=nil
    if key=="Team"then state.LastTeam=nil end
    if key=="AutoAbilities"and not value and matchController then
        run("Restore abilities",matchController.RestoreAbilities,false)
    end
end
local function syncMatchSettings()
    local desired={auto_next_stage=config.MatchEnd=="Next stage",
        auto_replay_stage=config.MatchEnd=="Replay"or(config.MatchEnd=="Next stage"and config.RetryStage),
        autoskip_waves=config.AutoWaveSkip,autostart=config.AutoVoteStart}
    for key,value in desired do
        if not state.Alive then return end
        if nativeSetting(key)~=value then
            local result,reason=adapter.Endpoints.invoke_server("toggle_setting",key,value,true)
            if result==false then return false,reason end
            task.wait(.15)
        end
    end
    return true
end
local function questClaims()
    local quests=adapter.Quests.get_quests()
    for id,quest in quests do
        if not state.Alive or not inLobby()then return end
        if adapter.Quests.is_claimable(quest)then adapter.Quests.claim(id)task.wait(.35)end
    end
    return true
end
local function dailyClaims()
    local statuses=adapter.Daily.statuses()
    for id,v in statuses do
        if not state.Alive then return end
        if v.ready then adapter.Daily.claim(id)task.wait(.35)end
    end
    return true
end
local function claim(endpoint)return function()return invoke(endpoint)end end
local function loadTeam()
    local result,reason=invoke("load_team_loadout",config.Team)
    if result~=false then state.LastTeam=config.Team end
    return result,reason
end
local function summon()
    local banner=data.Banners[config.Banner]
    if not banner or not banner.active or not banner.gem_cost then return false,"Choose a gem banner"end
    local count=tonumber(config.SummonAmount)or 1
    if(stats().gem_amount or 0)-banner.gem_cost*count<config.GemReserve then return false,"Gem reserve reached"end
    local before={}for id in collection().owned_units do before[id]=true end
    local result,reason=invoke("buy_from_banner",config.Banner,"gems",count)
    if result==false then return false,reason end
    state.Summons+=count
    task.wait(.8)
    if not state.Alive then return end
    for id,unit in collection().owned_units do
        if not before[id]then
            local definition=data.Units[unit.unit_id]
            if definition and table.find(config.StopRarities,definition.rarity)then
                local c=state.Controls.AutoSummon
                if c then c:Set(false)else config.AutoSummon=false end
                notify("Obtained "..tostring(definition.name or unit.unit_id))
            end
        end
    end
    return true
end
local function buy()
    local id=state.ShopMap[config.ShopItem]
    local item=id and(adapter.Gold.shop_items_for_sale or{})[id]
    if not item or(item.stock or 0)<=0 then return false,"Out of stock"end
    local amount=config.BuyTen and math.min(10,item.stock)or 1
    if item.gold_cost and(stats().gold_amount or 0)<item.gold_cost*amount then return false,"Not enough gold"end
    if item.gem_cost and(stats().gem_amount or 0)<item.gem_cost*amount then return false,"Not enough gems"end
    return invoke("buy_gold_shop_item",id,config.BuyTen)
end
local function enterStage()
    local id=state.StageMap[config.Stage]
    if not id then return false,"Select a stage"end
    if state.JoinedStage==id and adapter.Lobby.current_lobby==state.JoinedLobby then return true end
    local result,reason
    if data.Levels[id].sandbox then result,reason=invoke("playhub_enter_sandbox",id)
    else result,reason=invoke("playhub_enter_stage",id,config.FriendsOnly,config.Difficulty)end
    if type(result)~="string"then return false,reason end
    local gates=workspace:FindFirstChild("_GATES")
    local lobbies=gates and gates:FindFirstChild("Lobbies")
    local pod=lobbies and lobbies:WaitForChild(result,5)
    if not pod or not state.Alive then return false,"Lobby unavailable"end
    adapter.Lobby.current_lobby=result
    adapter.Lobby.current_lobby_model=pod
    state.JoinedStage=id state.JoinedLobby=result
    adapter.GUI.play_hub:open_lobby(pod)
    return true
end
local function startLobby()
    local id=adapter.Lobby.current_lobby
    if not id then return false,"Join a stage lobby first"end
    return invoke("request_start_game",id)
end
local function redeemCodes()
    adapter.Codes.refresh(true)
    task.wait(1)
    local list=adapter.Codes.data and adapter.Codes.data.codes or{}
    for _,code in list do
        if not state.Alive or not inLobby()then return end
        if not code.redeemed and not code.locked and code.for_you~=false then
            adapter.Codes.redeem(code.code)task.wait(.8)
        end
    end
    return true
end
local function stageMode(v)
    if v.sandbox then return "Sandbox"end
    if v.infinity_castle or v.cant_start then return nil end
    if v.legend_stage then return "Legend"end
    if v.is_raid or v._gamemode=="raid"then return "Raid"end
    if v.infinite then return "Infinite"end
    if v._is_actual_storymode~=false and v.story_level_rank and v.world and tostring(v.name):match("^Act %d")then return "Story"end
    return nil
end
local function refreshStages()
    local choices={}state.StageMap={}
    for id,v in data.Levels do
        if type(v)=="table"and stageMode(v)==config.Mode then
            local world=tostring(v.world or v.map or "")
            local label=world.." | "..tostring(v.name or id)
            if state.StageMap[label]then label=label.." | "..tostring(id)end
            state.StageMap[label]=id choices[#choices+1]=label
        end
    end
    table.sort(choices)
    local control=state.Controls.Stage
    if control then control:Refresh(choices,table.find(choices,config.Stage)and config.Stage or nil)end
    return choices
end
local function refreshUnits()
    local choices={}state.UnitMap={}
    for id,unit in collection().owned_units do
        local definition=data.Units[unit.unit_id]
        local label=tostring(definition and definition.name or unit.unit_id).." | "..id:sub(1,8)
        choices[#choices+1]=label state.UnitMap[label]=id
    end
    table.sort(choices)
    if state.Controls.FeedUnit then state.Controls.FeedUnit:Refresh(choices,table.find(choices,config.FeedUnit)and config.FeedUnit or nil)end
    if state.Controls.Unit then state.Controls.Unit:Refresh(choices,table.find(choices,config.Unit)and config.Unit or nil)end
    return choices
end
local function refreshShop()
    local choices={}state.ShopMap={}
    for id,item in adapter.Gold.shop_items_for_sale or{}do
        if type(item)=="table"then
            local definition=data.Items[item.id or id]
            local label=tostring(definition and definition.name or item.id or id)
            if state.ShopMap[label]then label=label.." | "..tostring(id)end
            choices[#choices+1]=label state.ShopMap[label]=id
        end
    end
    table.sort(choices)
    if state.Controls.ShopItem then state.Controls.ShopItem:Refresh(choices,table.find(choices,config.ShopItem)and config.ShopItem or nil)end
    return choices
end
local function schedule(key,enabled,interval,callback)
    if not enabled or not inLobby()or state.Busy[key]then return end
    if os.clock()<(state.Next[key]or 0)then return end
    state.Next[key]=os.clock()+interval
    run(key,callback,false)
end
env.AxisAnimeCrusadersX.Actions={ClaimQuests=questClaims,ClaimDaily=dailyClaims,LoadTeam=loadTeam,
    Summon=summon,Buy=buy,EnterStage=enterStage,StartLobby=startLobby,RedeemCodes=redeemCodes,
    RefreshStages=refreshStages,RefreshUnits=refreshUnits,RefreshShop=refreshShop,SyncMatchSettings=syncMatchSettings}
local function createMatchController()
    local loader=require(framework.Loader)
    local core=require(framework.core.Services.UnitServiceCore)
    local placement=require(framework.core.Services.PlacementCore)
    local paths=require(framework.core.Services.PathService)
    local counts=service("PlacedCount")
    local controller={Candidates={},Segments={},Retry={},ChangedAuto={},Status="Idle"}
    local function value(model,key,default)
        local folder=model and model:FindFirstChild("_stats")
        local item=folder and folder:FindFirstChild(key)
        return item and item.Value or default
    end
    local function unitUUID(model)
        local folder=model:FindFirstChild("_stats")
        return folder and folder:GetAttribute("uuid")
    end
    local function cash()
        local folder=player:FindFirstChild("_stats")
        local amount=folder and folder:FindFirstChild("resource")
        return amount and amount.Value or 0
    end
    local function active()
        local folder=workspace:FindFirstChild("_DATA")
        local started=folder and folder:FindFirstChild("GameStarted")
        local finished=folder and folder:FindFirstChild("GameFinished")
        return not inLobby()and started and started.Value and finished and not finished.Value
    end
    function controller.Build()
        controller.Candidates={}controller.Segments={}controller.Retry={}
        local maxY=-math.huge
        for base,lanes in paths.PATH_CACHE do
            if base.Name=="pve"then
                for _,lane in lanes do
                    local total=math.max(.01,tonumber(lane.total_distance)or 1)
                    local traveled=0
                    for i=1,#lane.points-1 do
                        local a,b=lane.points[i].position,lane.points[i+1].position
                        if typeof(a)=="Vector3"and typeof(b)=="Vector3"and(b-a).Magnitude>.1 then
                            local length=(b-a).Magnitude
                            controller.Segments[#controller.Segments+1]={A=a,B=b,Progress=(traveled+length*.5)/total,
                                Start=traveled/total,Finish=(traveled+length)/total}
                            traveled+=length
                            maxY=math.max(maxY,a.Y,b.Y)
                        end
                    end
                end
            end
        end
        if #controller.Segments==0 then controller.Status="Waiting for paths"return end
        local used={}
        for index,segment in controller.Segments do
            local delta=segment.B-segment.A
            local sideways=Vector3.new(-delta.Z,0,delta.X)
            if sideways.Magnitude<.1 then continue end
            sideways=sideways.Unit
            for _,alpha in {.2,.6}do
                local center=segment.A:Lerp(segment.B,alpha)
                for _,offset in {-12,-7,-4,4,7,12}do
                    local point=center+sideways*offset
                    local key=math.round(point.X/2)..":"..math.round(point.Z/2)
                    if used[key]then continue end used[key]=true
                    local origin=Vector3.new(point.X,maxY+60,point.Z)
                    local direction=Vector3.new(0,-180,0)
                    local hit=placement.raycast(origin,direction)
                    if hit and hit.Normal.Y>.65 then
                        controller.Candidates[#controller.Candidates+1]={Point=hit.Position,Part=hit.Instance,
                            Ray={Origin=origin,Direction=direction.Unit},Progress=segment.Progress,Key=key}
                    end
                end
            end
        end
        controller.Status="Ready"
    end
    local function coverage(point,range)
        local score=0
        for _,segment in controller.Segments do
            local delta=segment.B-segment.A
            local length=delta.Magnitude
            local unit=delta/length
            local projection=(point-segment.A):Dot(unit)
            local distance=(point-(segment.A+unit*projection)).Magnitude
            local front=config.DeployZone=="Front"
            local back=config.DeployZone=="Back"
            local low,high=front and 0 or back and .6 or .3,front and .4 or back and 1 or .7
            if distance<range and segment.Progress>=low and segment.Progress<=high then
                local half=math.sqrt(range*range-distance*distance)
                score+=math.max(0,math.min(length,projection+half)-math.max(0,projection-half))
            end
        end
        return score
    end
    local function occupied(point,models)
        for _,model in models do
            local root=model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
            if root then
                local diff=root.Position-point
                if Vector2.new(diff.X,diff.Z).Magnitude<config.UnitSpacing then return true end
            end
        end
        return false
    end
    function controller.FindPosition(definition,models)
        local options={}
        for _,candidate in controller.Candidates do
            if(controller.Retry[candidate.Key]or 0)>os.clock()then continue end
            if not candidate.Part.Parent or not placement.is_valid_raycast_hit(candidate.Part,definition)then continue end
            if occupied(candidate.Point,models)then continue end
            local range=(tonumber(definition.range)or 15)*.95
            local closest,progress=math.huge,0
            for _,segment in controller.Segments do
                local delta=segment.B-segment.A
                local alpha=math.clamp((candidate.Point-segment.A):Dot(delta)/delta:Dot(delta),0,1)
                local distance=(candidate.Point-segment.A:Lerp(segment.B,alpha)).Magnitude
                if distance<closest then
                    closest=distance
                    progress=segment.Start+(segment.Finish-segment.Start)*alpha
                end
            end
            local low,high=0,.4
            if config.DeployZone=="Middle"then low,high=.3,.7 elseif config.DeployZone=="Back"then low,high=.6,1 end
            if progress<low or progress>high or closest>range-1 then continue end
            local score=coverage(candidate.Point,range)
            local target=config.DeployZone=="Front"and .2 or config.DeployZone=="Back"and .8 or .5
            score*=1-math.abs(progress-target)
            if score>0 then options[#options+1]={Candidate=candidate,Score=score}end
        end
        table.sort(options,function(a,b)return a.Score>b.Score end)
        local road=workspace:FindFirstChild("_road")
        for i=1,math.min(16,#options)do
            local candidate=options[i].Candidate
            local blocked=false
            for _,part in placement.partsInPartCheck(candidate.Point+Vector3.new(0,1.5,0),Vector3.new(3,2,3))or{}do
                if part:HasTag("blacklistobject")or(road and part:IsDescendantOf(road))or part.Name=="_hitbox"then blocked=true break end
            end
            if not blocked then return candidate end
        end
    end
    local function equipped()
        local result={}
        local c=collection()
        for slot,id in c.equipped_units do
            local owned=c.owned_units[id]
            local definition=owned and data.Units[owned.unit_id]
            if definition and table.find(config.DeploySlots,tostring(slot))then
                result[#result+1]={Slot=tonumber(slot)or 0,UUID=id,Owned=owned,Definition=definition}
            end
        end
        table.sort(result,function(a,b)
            if config.DeployPriority=="Farms first"then
                local fa,fb=(tonumber(a.Definition.farm_amount)or 0)>0,(tonumber(b.Definition.farm_amount)or 0)>0
                if fa~=fb then return fa end
            elseif config.DeployPriority=="Damage first"then
                local da=(tonumber(a.Definition.damage)or 0)/math.max(.1,tonumber(a.Definition.attack_cooldown)or 5)
                local db=(tonumber(b.Definition.damage)or 0)/math.max(.1,tonumber(b.Definition.attack_cooldown)or 5)
                if da~=db then return da>db end
            end
            if config.DeployPriority=="Cheapest"then
                local ca,cb=tonumber(a.Definition.cost)or 0,tonumber(b.Definition.cost)or 0
                if ca~=cb then return ca<cb end
            end
            return a.Slot<b.Slot
        end)
        return result
    end
    function controller.Deploy()
        if not active()then return false end
        if #controller.Candidates==0 then controller.Build()end
        local own=core.get_all_units_from_player(player)
        local all=game:GetService("CollectionService"):GetTagged("player_units")
        for _,entry in equipped()do
            local def=entry.Definition
            local wave=workspace:FindFirstChild("_wave_num")
            if config.AutoSellMatch and wave and wave.Value>=config.SellWave and table.find(config.SellSlots,tostring(entry.Slot))then continue end
            if(tonumber(def.farm_amount)or 0)>0 and wave and wave.Value>=config.FarmStopWave then continue end
            local placed=counts.count(entry.Owned.unit_id,player,entry.UUID)
            local cap=math.min(tonumber(def.spawn_cap)or 1,config.MaxPerUnit,config["SlotLimit"..entry.Slot]or 20)
            if placed>=cap or(controller.Retry[entry.UUID]or 0)>os.clock()then continue end
            local multiplier=core.calculate_spawn_cost_multiplier(entry.Owned.unit_id)
            local cost=(tonumber(def.cost)or math.huge)*(tonumber(multiplier)or 1)
            if cash()-cost<config.CashReserve then controller.DeployPending=true continue end
            local candidate
            if config.UseSavedPositions then candidate=controller.SavedPosition(entry,all)end
            if not candidate and(not config.UseSavedPositions or config.PositionFallback)then candidate=controller.FindPosition(def,all)end
            if not candidate then continue end
            controller.Retry[entry.UUID]=os.clock()+2
            local result,reason=adapter.Endpoints.invoke_server("spawn_unit",entry.UUID,candidate.Ray,0)
            if result then
                controller.Status="Placed "..tostring(def.name or entry.Owned.unit_id)
                controller.Retry[candidate.Key]=os.clock()+5
            else
                controller.Status=tostring(reason or "Trying another position")
                controller.Retry[candidate.Key]=os.clock()+30
            end
            return result
        end
        controller.Status="Waiting for cash or space"
        return false
    end
    function controller.Upgrade()
        if not active()then return end
        local options={}
        for _,model in core.get_all_units_from_player(player)do
            local id=value(model,"id")
            local definition=id and data.Units[id]
            local upgrade=tonumber(value(model,"upgrade",0))or 0
            local farm=(tonumber(value(model,"farm_amount",0))or 0)>0 or(definition and(tonumber(definition.farm_amount)or 0)>0)
            local wave=workspace:FindFirstChild("_wave_num")
            if farm and(config.FarmUpgradeMode=="Never"or(wave and wave.Value>=config.FarmStopWave))then continue end
            local nextUpgrade=definition and definition.upgrade and definition.upgrade[upgrade+1]
            local uuid=unitUUID(model)
            if uuid and nextUpgrade and upgrade<config.MaxUpgrade and(controller.Retry[uuid]or 0)<=os.clock()then
                local cost=(tonumber(nextUpgrade.cost)or math.huge)*(tonumber(core.calculate_upgrade_cost_multiplier(model))or 1)
                if cash()-cost>=config.UpgradeReserve then options[#options+1]={Model=model,UUID=uuid,Cost=cost,Upgrade=upgrade,Farm=farm,
                    Damage=(tonumber(value(model,"damage",0))or 0)/math.max(.1,tonumber(value(model,"attack_cooldown",5))or 5)}end
            end
        end
        table.sort(options,function(a,b)
            if config.FarmUpgradeMode=="Farms first"and a.Farm~=b.Farm then return a.Farm end
            if config.UpgradePriority=="Strongest first"and a.Damage~=b.Damage then return a.Damage>b.Damage end
            if config.UpgradePriority=="Priciest first"and a.Cost~=b.Cost then return a.Cost>b.Cost end
            if config.UpgradePriority=="Finish one first"and a.Upgrade~=b.Upgrade then return a.Upgrade>b.Upgrade end
            if config.UpgradePriority=="Lowest upgrade"and a.Upgrade~=b.Upgrade then return a.Upgrade<b.Upgrade end
            return a.Cost<b.Cost
        end)
        local option=options[1]
        if option then
            controller.Retry[option.UUID]=os.clock()+2
            local result=adapter.Endpoints.invoke_server("upgrade_unit_ingame",option.UUID)
            if result then controller.Status="Upgraded "..tostring(value(option.Model,"id","unit"))end
            return result
        end
    end
    function controller.Abilities()
        if not active()then return end
        local wave=workspace:FindFirstChild("_wave_num")
        local enemies=0
        for _,model in game:GetService("CollectionService"):GetTagged("pve_units")do
            if not model:HasTag("_DEAD_UNIT")and(tonumber(value(model,"health",0))or 0)>0 then enemies+=1 end
        end
        if(wave and wave.Value<config.AbilityFromWave)or enemies<config.AbilityMinEnemies then controller.RestoreAbilities()return end
        for _,model in core.get_all_units_from_player(player)do
            if not state.Alive or not config.AutoAbilities then return end
            local folder=model:FindFirstChild("_stats")
            local attack=value(model,"active_attack")
            local owned=value(model,"uuid")
            local unit=owned and collection().owned_units[owned]
            local enabled=unit and table.find(config.AbilitySlots,tostring(unit.equipped_slot))
            if enabled and folder and attack and tostring(attack)~="nil"and not folder:GetAttribute("AutoActiveServer")then
                local result=adapter.Endpoints.invoke_server("set_unit_auto_active",folder,true)
                if result~=false then controller.ChangedAuto[folder]=true end
                task.wait(.2)
            end
        end
    end
    function controller.RestoreAbilities()
        for folder in controller.ChangedAuto do
            if folder.Parent then pcall(adapter.Endpoints.invoke_server,"set_unit_auto_active",folder,false)end
        end
        table.clear(controller.ChangedAuto)
    end
    local function positionsFile()
        local map=loader.LevelData and loader.LevelData.map
        if not map then return nil end
        return "Axis/Positions/"..tostring(game.GameId).."/"..tostring(map):gsub("[^%w_%-]","_")..".json",map
    end
    function controller.SavePositions()
        if inLobby()then return false,"Enter a match first"end
        local file,map=positionsFile()
        if not file then return false end
        local spots={}
        for _,model in core.get_all_units_from_player(player)do
            local root=model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
            local uuid=value(model,"uuid")
            local unit=collection().owned_units[uuid]
            if root and unit then spots[#spots+1]={UnitId=unit.unit_id,Position={root.Position.X,root.Position.Y,root.Position.Z}}end
        end
        if #spots==0 then return false,"No placed units"end
        for _,folder in {"Axis","Axis/Positions","Axis/Positions/"..tostring(game.GameId)}do if not isfolder(folder)then makefolder(folder)end end
        writefile(file,game:GetService("HttpService"):JSONEncode({Version=1,Map=map,Spots=spots}))
        controller.Saved=nil controller.SavedMap=nil
        return true
    end
    function controller.SavedPosition(entry,models)
        local file,map=positionsFile()
        if not file then return nil end
        if controller.SavedMap~=map then
            controller.SavedMap=map controller.Saved={}
            if isfile(file)then
                local ok,result=pcall(function()return game:GetService("HttpService"):JSONDecode(readfile(file))end)
                if ok and result.Map==map and type(result.Spots)=="table"then controller.Saved=result.Spots end
            end
        end
        for _,spot in controller.Saved do
            if spot.UnitId~=entry.Owned.unit_id or type(spot.Position)~="table"or #spot.Position~=3 then continue end
            local point=Vector3.new(spot.Position[1],spot.Position[2],spot.Position[3])
            if(controller.Retry["saved:"..tostring(point)]or 0)>os.clock()then continue end
            if occupied(point,models)then continue end
            local origin=point+Vector3.new(0,60,0)
            local hit=placement.raycast(origin,Vector3.new(0,-180,0))
            if hit and placement.is_valid_raycast_hit(hit.Instance,entry.Definition)then
                return {Point=hit.Position,Key="saved:"..tostring(point),Ray={Origin=origin,Direction=Vector3.new(0,-1,0)}}
            end
        end
    end
    function controller.Targeting()
        if not active()then return end
        for _,model in core.get_all_units_from_player(player)do
            if not state.Alive or not config.AutoTargeting then return end
            local uuid=unitUUID(model)
            if uuid and value(model,"priority")~=config.AttackPriority then
                adapter.Endpoints.invoke_server("cycle_priority",uuid,config.AttackPriority)
                task.wait(.15)
            end
        end
    end
    function controller.Sell()
        if not active()then return end
        local wave=workspace:FindFirstChild("_wave_num")
        if not wave or wave.Value<config.SellWave then return end
        for _,model in core.get_all_units_from_player(player)do
            if not state.Alive or not config.AutoSellMatch then return end
            local owned=value(model,"uuid")
            local unit=owned and collection().owned_units[owned]
            if unit and table.find(config.SellSlots,tostring(unit.equipped_slot))then
                local uuid=unitUUID(model)
                if uuid then adapter.Endpoints.invoke_server("sell_unit_ingame",uuid)task.wait(.2)end
            end
        end
    end
    function controller.ClearVisuals()
        if controller.VisualFolder then controller.VisualFolder:Destroy()controller.VisualFolder=nil end
        controller.VisualKey=nil
    end
    function controller.Visuals()
        if inLobby()or not(config.ShowPaths or config.ShowPlacement)then controller.ClearVisuals()return end
        if #controller.Segments==0 then controller.Build()end
        local key=tostring(loader.LevelData and loader.LevelData.id)..tostring(#core.get_all_units_from_player(player))..tostring(config.ShowPaths)..tostring(config.ShowPlacement)..
            tostring(config.PathColor)..tostring(config.PlacementColor)
        if controller.VisualKey==key then return end
        controller.ClearVisuals()
        local folder=Instance.new("Folder")folder.Name="AxisACXVisuals"folder.Parent=workspace
        controller.VisualFolder=folder controller.VisualKey=key
        local function part(name,size,cf,color)
            local p=Instance.new("Part")p.Name=name p.Anchored=true p.CanCollide=false
            p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Material=Enum.Material.SmoothPlastic
            p.Size=size p.CFrame=cf p.Color=color p.Transparency=.3 p.Parent=folder
            return p
        end
        if config.ShowPaths then
            for _,segment in controller.Segments do
                local a,b=segment.A+Vector3.new(0,.4,0),segment.B+Vector3.new(0,.4,0)
                part("Path",Vector3.new(.22,.22,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),config.PathColor)
            end
        end
        if config.ShowPlacement then
            local own=core.get_all_units_from_player(player)
            for _,entry in equipped()do
                local candidate=controller.FindPosition(entry.Definition,own)
                if candidate then
                    part("Placement",Vector3.new(2,.2,2),CFrame.new(candidate.Point+Vector3.new(0,.2,0)),config.PlacementColor)
                end
            end
        end
    end
    function controller.Step()
        if inLobby()then return end
        local level=loader.LevelData and loader.LevelData.id
        if controller.Level~=level or controller.LevelData~=loader.LevelData then
            controller.Level=level controller.LevelData=loader.LevelData
            controller.Candidates={}controller.Segments={}controller.Retry={}controller.ClearVisuals()
        end
        controller.DeployPending=false
        local upgraded
        if config.UpgradeTiming=="Upgrade first"and config.AutoUpgrade then upgraded=controller.Upgrade()end
        local deployed
        if config.AutoDeploy and not upgraded then deployed=controller.Deploy()end
        if not state.Alive then return end
        if config.AutoUpgrade and config.UpgradeTiming~="Upgrade first"then
            local allow=config.UpgradeTiming=="Parallel"or not deployed
            if config.UpgradeTiming=="Place all first"and controller.DeployPending then allow=false end
            if allow then controller.Upgrade()end
        end
    end
    controller.Cash=cash
    controller.OwnUnits=function()return core.get_all_units_from_player(player)end
    return controller
end

local function createMacroController()
    local native=adapter.GUI.auto_play_client
    local http=game:GetService("HttpService")
    local controller={Records={},Status="Idle",Playing=false}
    local function result(value)
        if type(value)~="table"then return false,"No response"end
        controller.Status=tostring(value.message or(value.ok and "Done"or "Unavailable"))
        return value.ok==true,controller.Status
    end
    local function pauseAutomation()
        if controller.Previous then return end
        controller.Previous={}
        for _,key in {"AutoDeploy","AutoUpgrade","AutoAbilities","AutoJoin","AutoStart"}do
            controller.Previous[key]=config[key]
            if state.Controls[key]then state.Controls[key]:Set(false)end
        end
    end
    local function resumeAutomation()
        for key,enabled in controller.Previous or{}do
            if state.Controls[key]then state.Controls[key]:Set(enabled)end
        end
        controller.Previous=nil
    end
    function controller.Refresh()
        local response=adapter.Endpoints.invoke_server("auto_play_record_list")
        if not response or not response.ok then return false,response and response.message end
        controller.Records={}
        local items={}
        for _,record in response.list or{}do
            local map=record.map or record.key or record.id
            if type(map)=="string"then
                local label=tostring(record.name or map)
                controller.Records[label]=map items[#items+1]=label
            end
        end
        table.sort(items)
        if state.Controls.MacroSelected then state.Controls.MacroSelected:Refresh(items,table.find(items,config.MacroSelected)and config.MacroSelected or nil)end
        return true
    end
    function controller.Record(mode)
        if not native then return false,"Macro service unavailable"end
        if native.state.on then return false,"Stop playback first"end
        local response=native:record_start(mode)
        if response.ok then pauseAutomation()controller.Recording=true end
        return result(response)
    end
    function controller.Save()
        if not native then return false end
        local response=native:record_stop(true)
        controller.Recording=false
        resumeAutomation()
        if response.ok then
            task.wait(1.6)
            controller.Refresh()
        end
        return result(response)
    end
    function controller.Discard()
        if not native then return false end
        local response=native:record_stop(false)
        controller.Recording=false resumeAutomation()
        return result(response)
    end
    function controller.Play(backup)
        if not native then return false,"Macro service unavailable"end
        if inLobby()then return false,"Enter the recorded map first"end
        if player:GetAttribute("MacroRec")=="on"or player:GetAttribute("MacroRec")=="armed"then return false,"Stop recording first"end
        local map=type(backup)=="table"and backup.Map or controller.Records[config.MacroSelected]or native:rec_map_key()
        if map~=native:rec_map_key()then return false,"Recording belongs to another map"end
        local response=type(backup)=="table"and {ok=true,rec=backup.Recording}or adapter.Endpoints.invoke_server("auto_play_record_get",map)
        if not response or not response.ok or type(response.rec)~="table"or #(response.rec.acts or{})==0 then return false,"No recording for this map"end
        if controller.Playing or native.state.on then return false,"Playback already active"end
        pauseAutomation()
        controller.Backup={Preset=http:JSONDecode(http:JSONEncode(native:preset())),Slot=native.state.sel}
        native:save_team_to_preset()
        local preset=native:preset()
        preset.pm="rec"preset.sm=false
        native.recFetch[map]={state="ready",rec=response.rec}
        native._modeKey=nil
        local ok=native:set_on(true)
        if not ok then
            native.state.p[controller.Backup.Slot]=controller.Backup.Preset
            controller.Backup=nil resumeAutomation()
            return false,"Playback could not start"
        end
        controller.Playing=true controller.Status="Playing "..map
        return true
    end
    function controller.Pause(paused)
        if not controller.Playing then return false,"No active playback"end
        local ok=native:pause(paused)
        controller.Status=paused and "Paused"or "Playing"
        return ok~=false
    end
    function controller.Stop(resume)
        if controller.Playing and native then native:set_on(false)end
        if controller.Backup and native then
            native.state.p[controller.Backup.Slot]=controller.Backup.Preset
            native.state.sel=controller.Backup.Slot
            native:flush()
        end
        controller.Backup=nil controller.Playing=false controller.Status="Stopped"
        if resume~=false then resumeAutomation()end
        return true
    end
    function controller.Delete()
        local map=controller.Records[config.MacroSelected]
        if not map then return false,"Select a recording"end
        if controller.Playing then return false,"Stop playback first"end
        local response=adapter.Endpoints.invoke_server("auto_play_record_delete",map)
        controller.Refresh()
        return result(response)
    end
    function controller.BackupRecording()
        local map=controller.Records[config.MacroSelected]or(native and native:rec_map_key())
        if not map then return false,"Select a recording"end
        local response=adapter.Endpoints.invoke_server("auto_play_record_get",map)
        if not response or not response.ok or not response.rec then return false,"Recording unavailable"end
        local directory="Axis/Macros/"..tostring(game.GameId)
        for _,folder in {"Axis","Axis/Macros",directory}do if not isfolder(folder)then makefolder(folder)end end
        local name=tostring(config.MacroName):gsub("[^%w_%-]","_"):sub(1,60)
        if name==""then name=map:gsub("[^%w_%-]","_")end
        writefile(directory.."/"..name..".json",http:JSONEncode({Version=1,GameId=game.GameId,Map=map,Recording=response.rec}))
        controller.RefreshBackups()
        return true
    end
    function controller.RefreshBackups()
        local directory="Axis/Macros/"..tostring(game.GameId)
        controller.Backups={}
        local items={}
        if isfolder(directory)then
            for _,file in listfiles(directory)do
                local name=file:match("([^/\\]+)%.json$")
                if name then controller.Backups[name]=file items[#items+1]=name end
            end
        end
        table.sort(items)
        if state.Controls.MacroBackup then state.Controls.MacroBackup:Refresh(items,table.find(items,config.MacroBackup)and config.MacroBackup or nil)end
        return true
    end
    function controller.PlayBackup()
        local file=controller.Backups and controller.Backups[config.MacroBackup]
        if not file or not isfile(file)then return false,"Select a backup"end
        local ok,backup=pcall(function()return http:JSONDecode(readfile(file))end)
        if not ok or type(backup)~="table"or backup.GameId~=game.GameId or type(backup.Recording)~="table"then return false,"Invalid backup"end
        return controller.Play(backup)
    end
    function controller.IsBusy()
        local status=player:GetAttribute("MacroRec")
        return controller.Playing or(native and native.state.on)or status=="on"or status=="armed"
    end
    function controller.Update()
        local status=player:GetAttribute("MacroRec")
        if status=="on"then controller.Status="Recording | "..tostring(player:GetAttribute("MacroRecActs")or 0).." actions"
        elseif status=="armed"then controller.Status="Recording next match"
        elseif controller.Playing and not native.state.on then controller.Stop()end
        if state.MacroLabel then state.MacroLabel:SetText(controller.Status)end
    end
    return controller
end

local function createNativeSettingsController()
    local definitions=require(framework.Data.Settings)
    local controller={Controls={},Pending={},Applied={},Baseline={}}
    controller.Automations={
        {"card_auto_pick","Auto pick cards"},{"auto_place_phantoms","Auto place phantoms"},
        {"auto_sell_farms","Sell farms on last wave"},{"auto_upgrade_on_move","Keep upgrades on reposition"},
        {"auto_sprint","Auto sprint"},{"auto_lock","Lock summoned Mythics and Secrets"},
        {"auto_ainz_wish","Auto Einz wishes"},{"auto_higuruma","Auto Higuru trial"},
        {"auto_griffith","Auto Falcon sacrifice"},{"auto_augment_portals","Portal augmentation"}}
    controller.Performance={
        {"auto_optimization","Game auto optimization"},{"low_quality","Low quality effects"},
        {"particle_quality","Particle quality"},{"disable_effects","Hide attack effects"},
        {"disable_other_fx","Hide other players' effects"},{"disable_kill_fx","Hide kill effects"},
        {"bp_enemy_effects","Hide special enemy effects"},{"hide_trait_aura","Hide trait auras"},
        {"trait_aura_amount","Trait aura amount"},{"hide_pets_aura","Hide unit auras"},
        {"TURN_OFF_GILDED","Hide gilded effects"},{"disable_attack_animations","Hide attack animations"},
        {"pause_unit_idle_animations","Pause idle animations"},{"lod_enemy_animations","Cull far enemy animations"},
        {"lod_enemy_movement","Reduce far enemy updates"},{"light_unit_facing","Lighter unit turning"},
        {"low_detail_units","Low detail units"},{"hide_other_units","Hide other players' units"},
        {"no_light_shadows","Disable light shadows"},{"low_quality_shadows","Smooth lighting"},
        {"low_quality_textures","Hide textures"},{"hide_map_flowers","Hide map flowers"},
        {"post_effects","Bloom and sun rays"},{"hud_animations","HUD animations"},
        {"show_damage_text","Hide damage numbers"},{"hide_ability_cutscenes","Hide ability cutscenes"},
        {"skip_summon","Skip summon animations"},{"lobby_pet_visibility","Other players' pets"},
        {"lobby_pet_range","Pet render distance"},{"lobby_effect_quality","Lobby effects"},
        {"lobby_npc_animations","NPC animation distance"},{"hide_other_pets","Hide other players' pets"},
        {"QUALITY_VIEWPORTS","High quality previews"},{"disable_dialogue","Skip boss dialogue"}}
    function controller.Read(id)
        local folder=player:FindFirstChild("_settings")
        local value=folder and folder:FindFirstChild(id)
        if value then return value.Value end
        local profile=adapter.Collection.session.profile_data.settings
        if profile[id]~=nil then return profile[id]end
        return definitions[id]and definitions[id].default or false
    end
    function controller.Register(section,id,name)
        local definition=definitions[id]
        if type(definition)~="table"or definition.hidden then return end
        local current=controller.Read(id)
        controller.Baseline[id]=current
        local options={Name=name,Flag="ACX_Native_"..id,Default=current,Callback=function(value)
            controller.Pending[id]=value
        end}
        local control
        if type(definition.choices)=="table"then
            local choices={}
            for _,choice in definition.choices do choices[#choices+1]=choice.Id end
            options.Items=choices control=section:Dropdown(options)
        elseif definition.min~=nil and definition.max~=nil then
            options.Min=definition.min options.Max=definition.max options.Decimals=1
            control=section:Slider(options)
        elseif type(current)=="boolean"then
            control=section:Toggle(options)
        end
        if control then controller.Controls[id]=control end
        return control
    end
    function controller.Step()
        if type(setfpscap)=="function"and type(getfpscap)=="function"then
            if config.FPSLimit then
                if controller.OriginalFPS==nil then controller.OriginalFPS=getfpscap()end
                if controller.LastFPS~=config.FPSCap then setfpscap(config.FPSCap)controller.LastFPS=config.FPSCap end
            elseif controller.OriginalFPS~=nil then
                setfpscap(controller.OriginalFPS)controller.OriginalFPS=nil controller.LastFPS=nil
            end
        end
        for id,value in controller.Pending do
            if not state.Alive then return end
            if controller.Read(id)~=value then
                local ok,result=pcall(adapter.Endpoints.invoke_server,"toggle_setting",id,value,true)
                if not ok or result==false then
                    state.Errors["Setting "..id]=not ok and tostring(result)or "Setting rejected"
                    if controller.Pending[id]==value then controller.Pending[id]=nil end
                    continue
                end
            end
            controller.Applied[id]=value state.Errors["Setting "..id]=nil
            if controller.Pending[id]==value then controller.Pending[id]=nil end
            task.wait(.15)
        end
    end
    function controller.RestoreFPS()
        if controller.OriginalFPS~=nil and type(setfpscap)=="function"then
            pcall(setfpscap,controller.OriginalFPS)
            controller.OriginalFPS=nil controller.LastFPS=nil
        end
    end
    function controller.Preset(name)
        local values={auto_optimization=false,low_quality=true,particle_quality="medium",disable_kill_fx=true,
            skip_summon=true,lobby_effect_quality="medium",lobby_pet_visibility="friends",lobby_pet_range=50,
            no_light_shadows=true,pause_unit_idle_animations=true,low_detail_units=true}
        for _,entry in controller.Performance do
            local id=entry[1]
            if values[id]==nil and controller.Controls[id]then
                local definition=definitions[id]
                if definition.default~=nil then values[id]=definition.default
                elseif type(controller.Read(id))=="boolean"then values[id]=false end
            end
        end
        if name=="Performance"or name=="Maximum"then
            values.particle_quality="low"values.disable_other_fx=true values.hide_trait_aura=true
            values.trait_aura_amount=0 values.hide_pets_aura=true values.lod_enemy_animations=true
            values.lod_enemy_movement=true values.light_unit_facing=true values.low_quality_shadows=true
            values.hide_map_flowers=true values.post_effects=false values.hud_animations=false
            values.show_damage_text=true values.hide_ability_cutscenes=true values.lobby_pet_visibility="none"
            values.lobby_pet_range=0 values.lobby_effect_quality="low"values.lobby_npc_animations=50
        end
        if name=="Maximum"then
            values.disable_effects=true values.disable_attack_animations=true values.hide_other_units=true
            values.low_quality_textures=true values.bp_enemy_effects=true values.TURN_OFF_GILDED=true
            values.QUALITY_VIEWPORTS=false values.lobby_npc_animations=0
        end
        for id,value in values do
            local control=controller.Controls[id]
            if control then control:Set(value)end
        end
        return true
    end
    function controller.RestoreSession()
        for _,entry in controller.Performance do
            local control=controller.Controls[entry[1]]
            if control then control:Set(controller.Baseline[entry[1]])end
        end
        return true
    end
    return controller
end

local function createInventoryController()
    local controller={Foods={},Capsules={}}
    state.InventoryArmed={}
    local levelService=require(framework.core.Services.LevelServiceCore)
    for id,definition in data.Items do
        if type(definition)=="table"and type(definition.usage)=="table"and not definition.HideItem then
            local label=tostring(definition.name or id).." | "..id
            if definition.usage.type=="xp_feed"then controller.Foods[label]=id end
            if definition.usage.type=="capsule"and definition.usage_from_inventory then controller.Capsules[label]=id end
        end
    end
    function controller.List(kind)
        local result={}
        for label in controller[kind]do result[#result+1]=label end
        table.sort(result)return result
    end
    local function inventory()return adapter.Collection.session.inventory.inventory_profile_data.normal_items end
    function controller.Feed()
        if not inLobby()then return false,"Return to the lobby"end
        local uuid=state.UnitMap[config.FeedUnit]
        local unit=uuid and collection().owned_units[uuid]
        if not unit then return false,"Select a unit"end
        if levelService.calculate_level(unit.unit_id,unit.xp or 0)>=config.FeedLevel then return false,"Target level reached"end
        local items={}
        local remaining=config.FeedBatch
        for _,label in config.FeedFoods do
            local id=controller.Foods[label]
            local amount=id and math.min(tonumber(inventory()[id])or 0,remaining)or 0
            if amount>0 then items[id]=amount remaining-=amount end
            if remaining<=0 then break end
        end
        if next(items)==nil then return false,"No selected food available"end
        return invoke("level_up_feed",uuid,items)
    end
    function controller.Open()
        if not inLobby()then return false,"Return to the lobby"end
        for _,label in config.CapsuleItems do
            local id=controller.Capsules[label]
            local count=id and tonumber(inventory()[id])or 0
            if count>0 then return invoke("use_item",id,{use10=config.CapsuleBatch=="10"and count>=10})end
        end
        return false,"No selected capsules available"
    end
    return controller
end

matchController=createMatchController()
state.Match=matchController
macroController=createMacroController()
state.Macros=macroController
nativeSettings=createNativeSettingsController()
state.NativeSettings=nativeSettings
inventoryController=createInventoryController()
state.Inventory=inventoryController
local uiOk,uiError=pcall(function()
    library=assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/lofaif1234/axisui/main/source/library.lua")))()
    nativeUnload=library.Unload
    function library:Unload()unload()end
    for _,holder in {library.Holder.Instance,library.UnusedHolder.Instance}do
        holder.Parent=player:WaitForChild("PlayerGui")
        for _,v in holder:GetDescendants()do if v:IsA("GuiBase2d")then v.AutoLocalize=false end end
    end
    library.MenuKeybind=tostring(Enum.KeyCode.RightShift)
    local logo=library.Folders.Assets.."/axis-logo.png"
    if not isfile(logo)then writefile(logo,game:HttpGet("https://raw.githubusercontent.com/lofaif1234/axisui/main/assets/axis-logo.png"))end
    local originalKeybind=library.Sections.Keybind
    library.Sections.Keybind=function(section,options)
        if options and options.Flag=="MenuBind"then return{}end
        return originalKeybind(section,options)
    end
    window=library:Window({Name="",SubName="",Logo=getcustomasset(logo),Wordmark=true,GameName="Anime Crusaders X"})
    library.Sections.Keybind=originalKeybind
    library.SetFlags.MenuBind=function()end library.Flags.MenuBind=nil
    local function toggle(section,key,name,bind)
        local c
        c=section:Toggle({Name=name,Flag="ACX_"..key,Default=config[key],Callback=function(v)
            if key=="AutoFeed"or key=="AutoCapsules"then
                if v and(not state.Ready or library.RestoringConfig)then
                    set(key,false)
                    task.defer(function()if state.Alive and c then c:Set(false)end end)
                    return
                end
                state.InventoryArmed[key]=v==true
            end
            set(key,v)
        end})
        state.Controls[key]=c
        if bind then c:GetBind({Flag="ACX_"..key.."Key",Default=Enum.KeyCode.Backspace,Mode="Toggle",
            Callback=function(v)if state.Ready and not library.RestoringConfig then c:Set(v)end end})end
        return c
    end
    local function dropdown(section,key,name,items,multi,callback)
        local c=section:Dropdown({Name=name,Flag="ACX_"..key,Default=config[key],Items=items,Multi=multi==true,
            Callback=function(v)set(key,multi and table.clone(v)or v)if callback then callback(v)end end})
        state.Controls[key]=c return c
    end
    local function slider(section,key,name,min,max,step)
        local c=section:Slider({Name=name,Flag="ACX_"..key,Default=config[key],Min=min,Max=max,Decimals=step or 1,Callback=function(v)set(key,v)end})
        state.Controls[key]=c return c
    end
    local function button(section,name,key,callback)
        return section:Button({Name=name,Callback=function()if state.Ready then run(key,callback,true)end end})
    end
    local macros=window:Page({Name="Macros",Icon="7734051052"})
    local recording=macros:Section({Name="Recorder",Side=1})
    state.MacroLabel=recording:Label("Idle")
    button(recording,"Record now","Record",function()return macroController.Record("now")end)
    button(recording,"Record next match","Record",function()return macroController.Record("next")end)
    button(recording,"Stop and save","Record stop",macroController.Save)
    button(recording,"Discard recording","Record discard",macroController.Discard)
    local playback=macros:Section({Name="Playback",Side=2})
    dropdown(playback,"MacroSelected","Recording",{})
    toggle(playback,"MacroAutoRun","Auto play recording",true)
    button(playback,"Refresh recordings","Recordings",macroController.Refresh)
    button(playback,"Play recording","Macro play",macroController.Play)
    button(playback,"Pause","Macro pause",function()return macroController.Pause(true)end)
    button(playback,"Resume","Macro pause",function()return macroController.Pause(false)end)
    button(playback,"Stop playback","Macro stop",function()state.Controls.MacroAutoRun:Set(false)return macroController.Stop()end)
    button(playback,"Delete recording","Macro delete",macroController.Delete)
    local backup=macros:Section({Name="Local backup",Side=1})
    backup:Textbox({Name="Name",Flag="ACX_MacroName",Default=config.MacroName,Placeholder="Recording name",Callback=function(v)set("MacroName",v)end})
    button(backup,"Save JSON backup","Macro backup",macroController.BackupRecording)
    dropdown(backup,"MacroBackup","Backup",{})
    button(backup,"Refresh backups","Macro backups",macroController.RefreshBackups)
    button(backup,"Play backup","Macro play",macroController.PlayBackup)
    local automation=window:Page({Name="Automation",Icon="7734051052"})
    local deploy=automation:Section({Name="Deployment",Side=1})
    toggle(deploy,"AutoDeploy","Auto deploy",true)
    dropdown(deploy,"DeploySlots","Slots",{"1","2","3","4","5","6"},true)
    dropdown(deploy,"DeployPriority","Priority",{"Slot order","Cheapest","Farms first","Damage first"})
    dropdown(deploy,"DeployZone","Zone",{"Front","Middle","Back"})
    slider(deploy,"MaxPerUnit","Max per unit",1,20)
    slider(deploy,"UnitSpacing","Spacing",3,12,.5)
    slider(deploy,"CashReserve","Cash reserve",0,50000,100)
    toggle(deploy,"UseSavedPositions","Use saved positions")
    toggle(deploy,"PositionFallback","Fallback to smart placement")
    button(deploy,"Save current positions","Save positions",matchController.SavePositions)
    slider(deploy,"MatchInterval","Action interval",.5,5,.1)
    button(deploy,"Deploy once","Deploy once",matchController.Deploy)
    local upgrade=automation:Section({Name="Upgrades",Side=2})
    toggle(upgrade,"AutoUpgrade","Auto upgrade",true)
    dropdown(upgrade,"UpgradePriority","Priority",{"Lowest upgrade","Cheapest","Strongest first","Priciest first","Finish one first"})
    dropdown(upgrade,"UpgradeTiming","Timing",{"Place all first","Deploy first","Parallel","Upgrade first"})
    slider(upgrade,"UpgradeReserve","Upgrade reserve",0,50000,100)
    dropdown(upgrade,"FarmUpgradeMode","Farm upgrades",{"Balanced","Farms first","Never"})
    slider(upgrade,"FarmStopWave","Stop farms from wave",1,200)
    slider(upgrade,"MaxUpgrade","Upgrade limit",1,30)
    button(upgrade,"Upgrade once","Upgrade once",matchController.Upgrade)
    local abilities=automation:Section({Name="Abilities",Side=2})
    toggle(abilities,"AutoAbilities","Auto abilities",true)
    slider(abilities,"AbilityFromWave","From wave",1,200)
    slider(abilities,"AbilityMinEnemies","Minimum enemies",0,30)
    dropdown(abilities,"AbilitySlots","Slots",{"1","2","3","4","5","6"},true)
    local limits=automation:Section({Name="Slot limits",Side=1})
    for slot=1,6 do slider(limits,"SlotLimit"..slot,"Slot "..slot,0,20)end
    local nativeAutomation=automation:Section({Name="Game automations",Side=1})
    for _,entry in nativeSettings.Automations do nativeSettings.Register(nativeAutomation,entry[1],entry[2])end
    local targeting=automation:Section({Name="Targeting and selling",Side=2})
    toggle(targeting,"AutoTargeting","Auto targeting",true)
    dropdown(targeting,"AttackPriority","Target",{"First","Last","Strongest","Weakest","Closest"})
    toggle(targeting,"AutoSellMatch","Auto sell",true)
    slider(targeting,"SellWave","Sell from wave",1,200)
    dropdown(targeting,"SellSlots","Sell slots",{"1","2","3","4","5","6"},true)
    local status=automation:Section({Name="Match",Side=2})
    state.MatchLabel=status:Label("Idle")
    button(status,"Enable auto play","Auto play",function()
        state.Controls.AutoDeploy:Set(true)
        state.Controls.AutoUpgrade:Set(true)
        state.Controls.AutoAbilities:Set(true)
        state.Controls.MatchEnd:Set("Next stage")
        state.Controls.AutoWaveSkip:Set(true)
        state.Controls.AutoVoteStart:Set(true)
        state.Controls.RetryStage:Set(true)
        return syncMatchSettings()
    end)
    button(status,"Stop automation","Stop automation",function()
        for _,key in {"AutoDeploy","AutoUpgrade","AutoAbilities","AutoJoin","AutoStart","AutoWaveSkip","AutoVoteStart"}do
            if state.Controls[key]then state.Controls[key]:Set(false)end
        end
        state.Controls.MatchEnd:Set("Manual")
        return syncMatchSettings()
    end)
    local performance=window:Page({Name="Performance",Icon="7733799969"})
    local presets=performance:Section({Name="Profiles",Side=1})
    for _,name in {"Balanced","Performance","Maximum"}do
        button(presets,name,"Performance profile",function()return nativeSettings.Preset(name)end)
    end
    button(presets,"Restore session settings","Performance restore",nativeSettings.RestoreSession)
    if type(setfpscap)=="function"and type(getfpscap)=="function"then
        toggle(presets,"FPSLimit","Custom FPS cap")
        slider(presets,"FPSCap","FPS limit",30,360,10)
    end
    local fx=performance:Section({Name="Effects",Side=1})
    local models=performance:Section({Name="Rendering and animation",Side=2})
    local lobbyPerf=performance:Section({Name="Lobby and interface",Side=2})
    for i,entry in nativeSettings.Performance do
        local section=i<=11 and fx or i<=22 and models or lobbyPerf
        nativeSettings.Register(section,entry[1],entry[2])
    end
    local visuals=window:Page({Name="Visuals",Icon="7733774602"})
    local pathsSection=visuals:Section({Name="Paths and placement",Side=1})
    local pathToggle=toggle(pathsSection,"ShowPaths","Enemy paths")
    pathToggle:Colorpicker({Flag="ACX_PathColor",Default=config.PathColor,Alpha=1,Callback=function(v)config.PathColor=v end})
    local placementToggle=toggle(pathsSection,"ShowPlacement","Placement preview")
    placementToggle:Colorpicker({Flag="ACX_PlacementColor",Default=config.PlacementColor,Alpha=1,Callback=function(v)config.PlacementColor=v end})
    local stages=window:Page({Name="Stages",Icon="7733992829"})
    local selection=stages:Section({Name="Stage selection",Side=1})
    dropdown(selection,"Mode","Mode",{"Story","Infinite","Legend","Raid","Sandbox"},false,refreshStages)
    dropdown(selection,"Stage","Stage",refreshStages())
    dropdown(selection,"Difficulty","Difficulty",{"Normal","Hard"})
    toggle(selection,"FriendsOnly","Friends only")
    button(selection,"Enter stage","Enter stage",enterStage)
    button(selection,"Start lobby","Start lobby",startLobby)
    button(selection,"Refresh stages","Refresh stages",function()refreshStages()return true end)
    local joining=stages:Section({Name="Lobby automation",Side=2})
    toggle(joining,"AutoJoin","Auto join",true)
    toggle(joining,"AutoStart","Auto start",true)
    slider(joining,"JoinInterval","Retry interval",10,60)
    local progression=stages:Section({Name="Story progression",Side=2})
    dropdown(progression,"MatchEnd","After completion",{"Manual","Next stage","Replay"})
    toggle(progression,"RetryStage","Replay if next unavailable")
    toggle(progression,"AutoWaveSkip","Auto skip waves",true)
    toggle(progression,"AutoVoteStart","Auto start match",true)
    button(progression,"Enable story run","Story run",function()
        state.Controls.MatchEnd:Set("Next stage")
        state.Controls.AutoWaveSkip:Set(true)
        state.Controls.AutoVoteStart:Set(true)
        state.Controls.RetryStage:Set(true)
        return syncMatchSettings()
    end)
    local units=window:Page({Name="Units",Icon="7743876054"})
    local summoning=units:Section({Name="Summoning",Side=1})
    local banners={}
    for id,v in data.Banners do if v.active and v.gem_cost then banners[#banners+1]=id end end table.sort(banners)
    dropdown(summoning,"Banner","Banner",banners)
    dropdown(summoning,"SummonAmount","Amount",{"1","10"})
    toggle(summoning,"AutoSummon","Auto summon",true)
    slider(summoning,"SummonInterval","Interval",2,20)
    slider(summoning,"GemReserve","Gem reserve",0,100000,50)
    dropdown(summoning,"StopRarities","Stop on rarity",{"Rare","Epic","Legendary","Mythic","Secret","Exclusive","Crusader"},true)
    button(summoning,"Summon now","Summon",summon)
    local teams=units:Section({Name="Teams",Side=2})
    dropdown(teams,"Team","Team",{"1","2","3","4","5","6","7","8","9","10"})
    toggle(teams,"AutoLoadTeam","Auto load team",true)
    button(teams,"Load team","Load team",loadTeam)
    button(teams,"Save equipped team","Save team",function()return invoke("save_team_loadout",config.Team)end)
    local owned=units:Section({Name="Collection",Side=2})
    dropdown(owned,"Unit","Unit",refreshUnits())
    button(owned,"Equip unit","Equip unit",function()local id=state.UnitMap[config.Unit]if not id then return false,"Select a unit"end return invoke("equip_unit",id)end)
    button(owned,"Unequip unit","Unequip unit",function()local id=state.UnitMap[config.Unit]if not id then return false,"Select a unit"end return invoke("unequip_unit",id)end)
    button(owned,"Refresh units","Refresh units",function()refreshUnits()return true end)
    local feed=units:Section({Name="Auto feed",Side=1})
    toggle(feed,"AutoFeed","Auto feed",true)
    dropdown(feed,"FeedUnit","Unit",refreshUnits())
    dropdown(feed,"FeedFoods","Food",inventoryController.List("Foods"),true)
    slider(feed,"FeedLevel","Target level",1,100)
    slider(feed,"FeedBatch","Items per feed",1,20)
    button(feed,"Feed now","Feed",inventoryController.Feed)
    local capsules=units:Section({Name="Capsules",Side=2})
    toggle(capsules,"AutoCapsules","Auto open capsules",true)
    dropdown(capsules,"CapsuleItems","Capsules",inventoryController.List("Capsules"),true)
    dropdown(capsules,"CapsuleBatch","Amount",{"1","10"})
    button(capsules,"Open now","Capsules",inventoryController.Open)
    local rewards=window:Page({Name="Rewards",Icon="7734056747"})
    local claims=rewards:Section({Name="Auto claim",Side=1})
    toggle(claims,"AutoQuests","Quests",true)
    toggle(claims,"AutoDaily","Login rewards")
    toggle(claims,"AutoBattlePass","Battle pass")
    toggle(claims,"AutoIndex","Unit index")
    slider(claims,"ClaimInterval","Interval",15,120)
    button(claims,"Claim quests","Quests",questClaims)
    button(claims,"Claim login rewards","Daily",dailyClaims)
    button(claims,"Claim battle pass","Battle pass",claim("claim_battlepass_rewards"))
    button(claims,"Claim unit index","Index",claim("claim_all_index"))
    button(claims,"Claim group rewards","Group",claim("ClaimGroupRewards"))
    local codes=rewards:Section({Name="Codes",Side=2})
    state.Controls.Code=codes:Textbox({Name="Code",Flag="ACX_Code",Default="",Placeholder="Enter code",Callback=function(v)set("Code",v)end})
    button(codes,"Redeem code","Redeem code",function()return adapter.Codes.redeem(config.Code)end)
    button(codes,"Redeem available codes","Redeem codes",redeemCodes)
    local shop=rewards:Section({Name="Gold shop",Side=2})
    dropdown(shop,"ShopItem","Item",refreshShop())
    toggle(shop,"BuyTen","Buy ten")
    toggle(shop,"AutoBuy","Auto buy",true)
    slider(shop,"BuyInterval","Interval",5,60)
    button(shop,"Buy item","Buy item",buy)
    button(shop,"Refresh stock","Refresh shop",function()refreshShop()return true end)
    local utility=window:Page({Name="Utility",Icon="7743878358"})
    local travel=utility:Section({Name="Lobby travel",Side=1})
    for _,entry in {{"Play","teleport_to_play"},{"Summon","teleport_to_summon"},{"Traits","teleport_to_traits_area"},
        {"Raids","teleport_to_raids_area"},{"Challenges","teleport_to_challenges"},{"Portals","teleport_to_portals_area"},
        {"Infinity Castle","teleport_to_infinity_castle"},{"Leaderboards","teleport_to_leaderboards_area"}}do
        button(travel,entry[1],"Travel",function()if not inLobby()then return false end adapter.Lobby[entry[2]]()return true end)
    end
    local windows=utility:Section({Name="Game menus",Side=2})
    for _,entry in {{"Play hub","play_hub"},{"Collection","collection_ui"},{"Teams","teams_select_ui"},
        {"Battle pass","battle_pass_ui"},{"Login rewards","daily_rewards_ui"},{"Gold shop","gold_shop_ui"}}do
        button(windows,entry[1],"Game menu",function()
            local object=adapter.GUI[entry[2]]
            if not object or type(object.toggle)~="function"then return false,"Menu unavailable"end
            object:toggle()return true
        end)
    end
    local session=utility:Section({Name="Session",Side=2})
    toggle(session,"AntiAFK","Anti AFK")
    toggle(session,"LoadOnTeleport","Load on teleport")
    button(session,"Rejoin","Rejoin",function()game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId,game.JobId,player)return true end)
    session:Button({Name="Unload script",Callback=unload})
    library:CreateSettingsPage(window)
    window:Init()
    state.Ready=true
    task.delay(2,function()
        if not state.Alive then return end
        run("Recordings",function()macroController.RefreshBackups()return macroController.Refresh()end,false)
    end)
    env.AxisAnimeCrusadersX.Library=library
    env.AxisAnimeCrusadersX.Window=window
end)
if not uiOk then state.Errors.Startup=tostring(uiError)unload()return end
local accumulator=0
connect(RunService.Heartbeat,function(dt)
    if not state.Alive or not state.Ready then return end
    accumulator+=dt if accumulator<.5 then return end accumulator=0
    macroController.Update()
    if not state.Busy.NativeSettings then run("NativeSettings",nativeSettings.Step,false)end
    if config.MacroAutoRun and not inLobby()and not macroController.IsBusy()and os.clock()>=(state.Next.MacroStart or 0)and workspace._DATA.GameStarted.Value and not workspace._DATA.GameFinished.Value and state.MacroStartedLevel~=require(framework.Loader).LevelData then
        state.Next.MacroStart=os.clock()+15
        run("Macro start",function()local ok,reason=macroController.Play()if ok then state.MacroStartedLevel=require(framework.Loader).LevelData end return ok,reason end,false)
    end
    if not macroController.IsBusy()then
        if config.AutoTargeting and os.clock()>=(state.Next.Targeting or 0)then state.Next.Targeting=os.clock()+5 run("Targeting",matchController.Targeting,false)end
        if config.AutoSellMatch and os.clock()>=(state.Next.Selling or 0)then state.Next.Selling=os.clock()+3 run("Selling",matchController.Sell,false)end
    end
    if state.MatchLabel then state.MatchLabel:SetText(matchController.Status)end
    if os.clock()>=(state.Next.Visuals or 0)then
        state.Next.Visuals=os.clock()+1
        run("Visuals",matchController.Visuals,false)
    end
    if not macroController.IsBusy()and not inLobby()and(config.AutoDeploy or config.AutoUpgrade)and os.clock()>=(state.Next.Match or 0)then
        state.Next.Match=os.clock()+config.MatchInterval
        run("Match",matchController.Step,false)
    end
    if not macroController.IsBusy()and not inLobby()and config.AutoAbilities and os.clock()>=(state.Next.Abilities or 0)then
        state.Next.Abilities=os.clock()+3
        run("Abilities",matchController.Abilities,false)
    end
    if os.clock()>=(state.Next.MatchSettings or 0)and not state.Busy.MatchSettings then
        state.Next.MatchSettings=os.clock()+3
        run("MatchSettings",syncMatchSettings,false)
    end
    if os.clock()>=(state.Next.Refresh or 0)then
        state.Next.Refresh=os.clock()+5
        local count=0 for _ in collection().owned_units do count+=1 end
        if state.UnitCount~=count then state.UnitCount=count refreshUnits()end
        if window.IsOpen then refreshShop()end
    end
    schedule("Feed",config.AutoFeed and state.InventoryArmed.AutoFeed,5,inventoryController.Feed)
    schedule("Capsules",config.AutoCapsules and state.InventoryArmed.AutoCapsules,5,inventoryController.Open)
    schedule("Quests",config.AutoQuests,config.ClaimInterval,questClaims)
    schedule("Daily",config.AutoDaily,config.ClaimInterval,dailyClaims)
    schedule("Battle pass",config.AutoBattlePass,config.ClaimInterval,claim("claim_battlepass_rewards"))
    schedule("Index",config.AutoIndex,config.ClaimInterval,claim("claim_all_index"))
    schedule("Summon",config.AutoSummon,config.SummonInterval,summon)
    schedule("Buy item",config.AutoBuy,config.BuyInterval,buy)
    schedule("Load team",config.AutoLoadTeam and state.LastTeam~=config.Team,15,loadTeam)
    schedule("Enter stage",config.AutoJoin,config.JoinInterval,enterStage)
    schedule("Start lobby",config.AutoStart and adapter.Lobby.current_lobby~=nil,10,startLobby)
end)
connect(player.Idled,function()
    if not state.Alive or not config.AntiAFK then return end
    local virtual=game:GetService("VirtualUser")
    pcall(function()virtual:CaptureController()virtual:ClickButton2(Vector2.zero)end)
end)
connect(player.OnTeleport,function(status)
    if status==Enum.TeleportState.Failed then state.Queued=false return end
    if not state.Alive or not config.LoadOnTeleport or state.Queued then return end
    if status~=Enum.TeleportState.Started and status~=Enum.TeleportState.InProgress then return end
    local queue=queue_on_teleport or queueonteleport or(type(syn)=="table"and syn.queue_on_teleport)
    if type(queue)~="function"then return end
    pcall(function()library:FlushAutosave()end)
    local ok=pcall(queue,[[if not game:IsLoaded()then game.Loaded:Wait()end
if game.GameId==7660436108 then
local ok,source=pcall(function()return game:HttpGet("https://raw.githubusercontent.com/smcpresezzi/xd/main/animecrusadersx.lua")end)
if ok then local run=loadstring(source)if run then pcall(run)end end
end]])
    state.Queued=ok
end)
return true
