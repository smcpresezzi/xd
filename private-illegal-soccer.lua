local source=[=====[
local PrivateSource=...
local Sources={
PrivateEditors=[====[
return function(ctx)
 local player=ctx.Player local input=ctx.Input local run=ctx.Run local http=game:GetService("HttpService")
 local editor={Points={{X=-.8,Y=.3,Move=.25,Pause=.05},{X=.8,Y=.5,Move=.12,Pause=0}},Actions={},Patterns={},Curve=0,Weight=1,Mirror=false,Randomize=false,Enabled=false,Preview=false}
 local active,charge,recording,recordStart,ghost,ghostTrack,ghostStart
 local selectedPoint=1 local selectedAction=1 local session local ownedJump=false
 editor.MirrorTech=false
 local jumpAt=0 local jumpCharacter local pendingJump
 local function jumpHeld()
  for _,event in ipairs(input:GetKeysPressed())do if ctx.Modules.Keybinds.Matches("Jump",event)then return true end end
  for _,pad in ipairs(input:GetConnectedGamepads())do
   for _,event in ipairs(input:GetGamepadState(pad))do if event.UserInputState==Enum.UserInputState.Begin and ctx.Modules.Keybinds.Matches("Jump",event)then return true end end
  end
  return false
 end
 local function releaseJump()
  if jumpCharacter~=player.Character then ownedJump=false pendingJump=nil return end
  if jumpHeld()then return end
  ctx.Modules.Movement.ReleaseJump()
  ownedJump=false
 end
 local function clone(t)return http:JSONDecode(http:JSONEncode(t))end
 local function notify(message)if ctx.Library then ctx.Library:Notification({Title="Axis Private",Description=message,Duration=4})end end
 local function own()return ctx.OwnsBall()end
 local function stop()
  active=nil session=nil
  pendingJump=nil
  if charge then pcall(ctx.Modules.ClientShoot.CancelCharge)charge=nil end
  if ownedJump then pcall(releaseJump)end
 end
 local function condition(name)
  local ch=player.Character local h=ch and ch:FindFirstChildOfClass("Humanoid")
  if name=="Possession"then return own()elseif name=="Loose ball"then return not ctx.Modules.Renderer.GetOwnedUserId()
  elseif name=="Airborne"then return h and not ctx.Modules.CharacterControllers.IsGrounded(ch,h)
  elseif name=="Grounded"then return h and ctx.Modules.CharacterControllers.IsGrounded(ch,h)end return true
 end
 local function record(action,extra)
  if not recording or active then return end
  local now=os.clock()local waitFor=now-(recordStart or now)recordStart=now
  table.insert(editor.Actions,{Action=action,Delay=math.clamp(waitFor,0,5),Condition="Always",Timeout=1,Duration=extra or .1})
 end
 local function wrap(t,key,name)
  if type(t[key])~="function"then return end
  ctx.Patch(t,key,function(original)return function(... )record(name)return original(...)end end)
 end
 wrap(ctx.Modules.ClientShoot,"HandleInputBegan","Charge")wrap(ctx.Modules.ClientShoot,"HandleInputEnded","Shoot")
 wrap(ctx.Modules.Dodge,"HandleInputBegan","Dribble")
 ctx.Connect(input.JumpRequest,function()record("Jump")end)
 ctx.Connect(input.InputBegan,function(event,processed)
  if not processed and ctx.Modules.Keybinds.Matches("RainbowFlick",event)then record("Flick")end
 end)
 local function start()
  if active or not ctx.CanAct()or #editor.Actions==0 then return end
  active={Actions=clone(editor.Actions),Index=1,At=os.clock(),Waiting=nil}session=nil
 end
 local function perform(a)
  if a.Action=="Wait"then return true end
  if a.Action=="Turn left"or a.Action=="Turn right"then
   local side=a.Action=="Turn left"and 1 or -1 if editor.MirrorTech then side=-side end
   local camera=workspace.CurrentCamera camera.CFrame=camera.CFrame*CFrame.Angles(0,math.rad(90)*side,0)return true
  elseif a.Action=="Jump"then
   if pendingJump then
    local ch=player.Character local h=ch and ch:FindFirstChildOfClass("Humanoid")
    local root=h and h.RootPart
    if ch~=jumpCharacter or not h then return false end
    if root and root.AssemblyLinearVelocity.Y>0 and not ctx.Modules.CharacterControllers.IsGrounded(ch,h)then pendingJump=nil return true end
    if os.clock()-jumpAt>.75 then return false end
    return nil
   end
   if jumpHeld()then return nil end
   local jumped=ctx.Modules.Movement.Jump()
   if jumped~=true then return nil end
   ownedJump=true jumpAt=os.clock()jumpCharacter=player.Character pendingJump=true return nil
  elseif a.Action=="Flick"then return ctx.Flick()
  elseif a.Action=="Dribble"then local i=ctx.Modules.Controls.CreateInput("Dribble")if not i then return false end ctx.Modules.Dodge.HandleInputBegan(i,false)ctx.Modules.Dodge.HandleInputEnded(i)return true
  elseif a.Action=="Charge"then
   if ctx.Modules.Controls.IsOnCooldown("Kick")or ctx.Modules.ClientShoot.IsCharging()then return false end
   charge=ctx.Modules.Controls.CreateInput("Kick")if not charge then return false end
   ctx.Modules.ClientShoot.HandleInputBegan(charge,false)return ctx.Modules.ClientShoot.IsCharging()
  elseif a.Action=="Shoot"then
   if not charge or not ctx.Modules.ClientShoot.IsCharging()then return false end
   ctx.Modules.ClientShoot.HandleInputEnded(charge)charge=nil return true
  end return false
 end
 local function mouthPoint(point,mouth,mirrored)
  return Vector3.new(mouth.PlanePosition.X,mouth.BottomY+(mouth.TopY-mouth.BottomY)*point.Y,mouth.PlanePosition.Z)
   +mouth.Lateral*mouth.HalfWidth*point.X*(mirrored and -1 or 1)
 end
 local function choosePattern()
  if not editor.Randomize then return clone(editor.Points),editor.Curve,editor.Mirror end
  local total=0 for _,p in ipairs(editor.Patterns)do if p.Enabled~=false then total+=p.Weight end end
  if total<=0 then return clone(editor.Points),editor.Curve,editor.Mirror end
  local n=math.random()*total
  for _,p in ipairs(editor.Patterns)do if p.Enabled~=false then n-=p.Weight if n<=0 then return clone(p.Points),p.Curve,p.Mirror end end end
 end
 function editor.Aim(original)
  if not editor.Enabled or not own()or not ctx.Modules.ClientShoot.IsCharging()then session=nil return end
  local goal=ctx.Goal()local mouth=goal and ctx.Mouth(goal)if not mouth then return end
  if not session then local points,curve,mirror=choosePattern()session={Points=points,Curve=curve,Mirror=mirror,Start=os.clock()}end
  local points=session.Points if not points or #points==0 then return end
  local elapsed=os.clock()-session.Start local index=1 local previous=points[1]local position=mouthPoint(previous,mouth,session.Mirror)
  local progress=1
  while index<=#points do
   local point=points[index]local duration=math.max(.02,point.Move)
   if elapsed<duration then local alpha=math.clamp(elapsed/duration,0,1)alpha=alpha*alpha*(3-2*alpha)progress=alpha
    position=mouthPoint(previous,mouth,session.Mirror):Lerp(mouthPoint(point,mouth,session.Mirror),alpha)break end
   elapsed-=duration position=mouthPoint(point,mouth,session.Mirror)
   if elapsed<point.Pause then break end elapsed-=point.Pause previous=point index+=1
  end
  position=ctx.SafeTarget(position,mouth)
  session.Solutions=session.Solutions or {}
  local function solved(point)
   if not session.Solutions[point]then session.Solutions[point]=ctx.Solve(mouthPoint(point,mouth,session.Mirror),original)end
   return session.Solutions[point]
  end
  local destination=points[math.min(index,#points)]
  local a,b=solved(previous),solved(destination)
  if a and b then
   local aim=table.clone(b)
   local direction=a.Direction:Lerp(b.Direction,progress)
   if direction.Magnitude>.001 then aim.Direction=direction.Unit aim.CameraCFrame=CFrame.lookAt(aim.Origin,aim.Origin+aim.Direction)end
   editor.LastTarget=position return aim
  end
 end
 function editor.CurveValue()
  local curve=session and session.Curve or editor.Curve
  local mirrored=session and session.Mirror or editor.Mirror
  return mirrored and -curve or curve
 end
 function editor.FinalTarget()
  local goal=ctx.Goal()local mouth=goal and ctx.Mouth(goal)
  local points=session and session.Points or editor.Points
  if mouth and #points>0 then return ctx.SafeTarget(mouthPoint(points[#points],mouth,session and session.Mirror or editor.Mirror),mouth)end
 end
 local function validate(data)
  assert(type(data)=="table"and type(data.Points)=="table"and #data.Points<=64,"Invalid point list")
  for _,v in ipairs(data.Points)do
   for _,k in ipairs({"X","Y","Move","Pause"})do assert(type(v[k])=="number"and v[k]==v[k]and math.abs(v[k])<100,"Invalid point")end
   v.X=math.clamp(v.X,-1,1)v.Y=math.clamp(v.Y,0,1)v.Move=math.clamp(v.Move,.02,3)v.Pause=math.clamp(v.Pause,0,3)
  end
  assert(type(data.Actions)=="table"and #data.Actions<=128,"Invalid action list")
  for _,a in ipairs(data.Actions)do
   assert(table.find({"Wait","Flick","Jump","Charge","Shoot","Dribble","Turn left","Turn right"},a.Action),"Unknown action")
   local delay=tonumber(a.Delay)or 0 local timeout=tonumber(a.Timeout)or 1
   assert(delay==delay and timeout==timeout and math.abs(delay)<1e6 and math.abs(timeout)<1e6,"Invalid action timing")
   a.Delay=math.clamp(delay,0,5)a.Timeout=math.clamp(timeout,.1,5)
   assert(table.find({"Always","Possession","Loose ball","Airborne","Grounded"},a.Condition or "Always"),"Unknown condition")
  end return data
 end
 local dataPath="Axis/Config/"..tostring(game.GameId).."/private-tech.json"
 local function save()
  writefile(dataPath,http:JSONEncode({Points=editor.Points,Actions=editor.Actions,Curve=editor.Curve,Patterns=editor.Patterns}))notify("Private presets saved")
 end
 local function load()
  if not isfile(dataPath)then return end
  local data=validate(http:JSONDecode(readfile(dataPath)))editor.Points=data.Points editor.Actions=data.Actions
  editor.Curve=math.clamp(tonumber(data.Curve)or 0,-1,1)
  editor.Patterns={}
  for _,pattern in ipairs(data.Patterns or {})do if #editor.Patterns<24 then
   validate({Points=pattern.Points,Actions={}})pattern.Weight=math.clamp(tonumber(pattern.Weight)or 1,1,100)pattern.Curve=math.clamp(tonumber(pattern.Curve)or 0,-1,1)table.insert(editor.Patterns,pattern)
  end end
 end
 local panel local labels={}local dots={}local selectedPattern=1
 local function create(class,properties,parent)local x=Instance.new(class)for k,v in pairs(properties)do x[k]=v end x.Parent=parent return x end
 local gui=create("ScreenGui",{Name="AxisPrivateEditor",ResetOnSpawn=false,DisplayOrder=120},player.PlayerGui)
 local frame=create("Frame",{Size=UDim2.fromOffset(520,360),Position=UDim2.new(.5,-260,.5,-180),BackgroundColor3=Color3.fromRGB(9,11,14),Visible=false},gui)
 create("UICorner",{CornerRadius=UDim.new(0,5)},frame)
 local function button(name,x,y,width,fn)
  local b=create("TextButton",{Text=name,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(20,24,30),Size=UDim2.fromOffset(width,28),Position=UDim2.fromOffset(x,y)},frame)
  create("UICorner",{CornerRadius=UDim.new(0,4)},b)ctx.Connect(b.Activated,fn)return b
 end
 local title=create("TextLabel",{Text="Custom feint",Active=true,BackgroundTransparency=1,TextColor3=Color3.fromRGB(51,145,255),Font=Enum.Font.GothamBold,TextSize=15,Size=UDim2.fromOffset(450,30),Position=UDim2.fromOffset(12,5),TextXAlignment=Enum.TextXAlignment.Left},frame)
 local dragInput,dragOrigin,dragPosition
 ctx.Connect(title.InputBegan,function(event)
  if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then
   dragInput=event dragOrigin=Vector2.new(event.Position.X,event.Position.Y)dragPosition=frame.AbsolutePosition
  end
 end)
 ctx.Connect(input.InputChanged,function(event)
  if not dragInput or not frame.Visible then return end
  if event~=dragInput and event.UserInputType~=Enum.UserInputType.MouseMovement then return end
  local delta=Vector2.new(event.Position.X,event.Position.Y)-dragOrigin
  local size=workspace.CurrentCamera.ViewportSize
  frame.Position=UDim2.fromOffset(math.clamp(dragPosition.X+delta.X,0,math.max(0,size.X-frame.AbsoluteSize.X)),math.clamp(dragPosition.Y+delta.Y,0,math.max(0,size.Y-frame.AbsoluteSize.Y)))
 end)
 ctx.Connect(input.InputEnded,function(event)if event==dragInput then dragInput=nil end end)
 button("X",478,6,30,function()frame.Visible=false end)
 panel=create("TextButton",{Text="",AutoButtonColor=false,Size=UDim2.fromOffset(480,180),Position=UDim2.fromOffset(20,44),BackgroundColor3=Color3.fromRGB(15,20,27)},frame)
 local goalView=create("ViewportFrame",{Name="CurrentGoal",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Active=false,Ambient=Color3.fromRGB(190,190,190),LightColor=Color3.new(1,1,1),LightDirection=Vector3.new(-1,-1,-1)},panel)
 local viewWorld=create("WorldModel",{},goalView)
 local viewCamera=create("Camera",{FieldOfView=35},goalView)goalView.CurrentCamera=viewCamera
 local shownGoal local viewAt=0
 local function updateGoalView()
  if not frame.Visible or os.clock()-viewAt<.5 then return end viewAt=os.clock()
  local goal=ctx.Goal()local mouth=goal and ctx.Mouth(goal)
  if not goal or not mouth then goalView.Visible=false return end
  goalView.Visible=true
  if shownGoal~=goal then
   shownGoal=goal viewWorld:ClearAllChildren()
   local parts={}
   local mesh=goal.Parent and goal.Parent:FindFirstChild("GoalMesh")
   if mesh then parts[1]=mesh else
    local parent=goal.Parent
    if parent then for _,part in ipairs(parent:GetDescendants())do
     if part:IsA("BasePart")and part.Transparency<.95 and part.Name:lower():find("goal")then parts[#parts+1]=part end
    end end
   end
   for _,part in ipairs(parts)do
    local ok,copy=pcall(function()return part:Clone()end)
    if ok and copy then
     for _,x in ipairs(copy:GetDescendants())do if x:IsA("LuaSourceContainer")or x:IsA("Constraint")or x:IsA("JointInstance")or x:IsA("BodyMover")then x:Destroy()end end
     if copy:IsA("BasePart")then copy.Anchored=true copy.CanCollide=false copy.CanTouch=false copy.CanQuery=false copy.LocalTransparencyModifier=0 end
     copy.Parent=viewWorld
    end
   end
  end
  local height=mouth.TopY-mouth.BottomY
  local center=Vector3.new(mouth.PlanePosition.X,(mouth.BottomY+mouth.TopY)/2,mouth.PlanePosition.Z)
  local forward=mouth.Forward
  local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  if root and forward:Dot(root.Position-center)<0 then forward=-forward end
  local ratio=mouth.HalfWidth*2/math.max(height,.1)
  local width=math.min(480,180*ratio)local displayHeight=width/ratio
  panel.Size=UDim2.fromOffset(width,displayHeight)
  panel.Position=UDim2.fromOffset(20+(480-width)*.5,44+(180-displayHeight)*.5)
  local distance=height*.5/math.tan(math.rad(viewCamera.FieldOfView*.5))
  viewCamera.CFrame=CFrame.lookAt(center+forward*distance,center)
 end
 create("UIStroke",{Color=Color3.fromRGB(51,145,255),Thickness=2},panel)
 for i=1,7 do create("Frame",{BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(29,36,45),Size=UDim2.new(0,1,1,0),Position=UDim2.fromScale(i/8,0)},panel)end
 for i=1,3 do create("Frame",{BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(29,36,45),Size=UDim2.new(1,0,0,1),Position=UDim2.fromScale(0,i/4)},panel)end
 local info=create("TextLabel",{Text="",BackgroundTransparency=1,TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamMedium,TextSize=12,Size=UDim2.fromOffset(480,24),Position=UDim2.fromOffset(20,228)},frame)
 local function redraw()
  for _,dot in ipairs(dots)do dot:Destroy()end table.clear(dots)
  for i,p in ipairs(editor.Points)do
   local dot=create("TextButton",{Text=tostring(i),TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=12,Size=UDim2.fromOffset(22,22),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale((p.X+1)/2,1-p.Y),BackgroundColor3=i==selectedPoint and Color3.fromRGB(51,145,255)or Color3.fromRGB(70,80,95)},panel)
   create("UICorner",{CornerRadius=UDim.new(1,0)},dot)dot.Activated:Connect(function()selectedPoint=i redraw()end)table.insert(dots,dot)
  end
  local p=editor.Points[selectedPoint]info.Text=p and string.format("Point %d / %d    Move %.2fs    Pause %.2fs",selectedPoint,#editor.Points,p.Move,p.Pause)or "Tap the goal in the order you want to aim"
 end
 ctx.Connect(panel.InputBegan,function(event)
  if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then
   local relative=Vector2.new(event.Position.X,event.Position.Y)-panel.AbsolutePosition
   for _,point in ipairs(editor.Points)do
    local pixel=Vector2.new((point.X+1)*.5*panel.AbsoluteSize.X,(1-point.Y)*panel.AbsoluteSize.Y)
    if(relative-pixel).Magnitude<14 then return end
   end
   if #editor.Points<64 then table.insert(editor.Points,{X=math.clamp(relative.X/panel.AbsoluteSize.X*2-1,-1,1),Y=math.clamp(1-relative.Y/panel.AbsoluteSize.Y,0,1),Move=.2,Pause=.05})selectedPoint=#editor.Points redraw()end
  end
 end)
 button("Remove",20,258,80,function()table.remove(editor.Points,selectedPoint)selectedPoint=math.clamp(selectedPoint,1,math.max(1,#editor.Points))redraw()end)
 button("Move back",105,258,70,function()if selectedPoint>1 then local i=selectedPoint editor.Points[i],editor.Points[i-1]=editor.Points[i-1],editor.Points[i]selectedPoint-=1 redraw()end end)
 button("Move next",180,258,70,function()if selectedPoint<#editor.Points then local i=selectedPoint editor.Points[i],editor.Points[i+1]=editor.Points[i+1],editor.Points[i]selectedPoint+=1 redraw()end end)
 button("Move -",255,258,70,function()local p=editor.Points[selectedPoint]if p then p.Move=math.max(.02,p.Move-.05)redraw()end end)
 button("Move +",330,258,70,function()local p=editor.Points[selectedPoint]if p then p.Move=math.min(3,p.Move+.05)redraw()end end)
 button("Pause +",405,258,85,function()local p=editor.Points[selectedPoint]if p then p.Pause=(p.Pause+.05)%1 redraw()end end)
 button("Save",20,298,80,function()local ok,err=pcall(save)if not ok then notify(tostring(err))end end)
 button("Load",105,298,80,function()local ok,err=pcall(load)if not ok then notify(tostring(err))end redraw()end)
 button("Clear",190,298,80,function()table.clear(editor.Points)redraw()end)
 local trails={}local marker=create("Part",{Name="AxisPrivateTarget",Shape=Enum.PartType.Ball,Size=Vector3.one*.5,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Material=Enum.Material.Neon,Color=Color3.fromRGB(51,145,255),Transparency=1},workspace.CurrentCamera)
 local function clearGhost()if ghost then ghost:Destroy()ghost=nil end end
 local samples={}
 local function previewGhost()
  clearGhost()local ch=player.Character if not ch or #samples<2 then return end
  local old=ch.Archivable ch.Archivable=true ghost=ch:Clone()ch.Archivable=old
  for _,x in ipairs(ghost:GetDescendants())do
   if x:IsA("LuaSourceContainer")or x:IsA("BodyMover")or x:IsA("Constraint")or x:IsA("Humanoid")then x:Destroy()
   elseif x:IsA("BasePart")then x.Anchored=true x.CanCollide=false x.CanTouch=false x.CanQuery=false x.Transparency=math.max(.5,x.Transparency)end
  end ghost.Parent=workspace.CurrentCamera ghostStart=os.clock()ghostTrack=table.clone(samples)
 end
 function editor.BuildUI(library,window)
  ctx.Library=library
  local page=window:Page({Name="Private",Icon="7734053495"})
  local tech=page:Section({Name="Custom tech",Side=1})
  local advancedControls={}
  local function advanced(section)
   return setmetatable({},{__index=function(_,key)return function(_,data)
    local result=section[key](section,data)
    if result then table.insert(advancedControls,result)if result.SetVisibility then result:SetVisibility(false)end end
    return result
   end end})
  end
  local basicTech=tech
  basicTech:Dropdown({Name="Choose a combo",Flag="PrivateComboPreset",Default="My recording",Items={"My recording","Flick + jump + shoot","Jump + shoot","Dribble + shoot"},Callback=function(value)
   if value=="My recording"then return end
   stop()editor.Actions={}
   local function add(name,delay,condition)table.insert(editor.Actions,{Action=name,Delay=delay,Condition=condition or "Always",Timeout=1.5})end
   if value=="Flick + jump + shoot"then add("Flick",0,"Possession")add("Jump",.1)add("Charge",.05,"Possession")add("Shoot",.4)
   elseif value=="Jump + shoot"then add("Jump",0,"Possession")add("Charge",.1,"Possession")add("Shoot",.4)
   else add("Dribble",0,"Possession")add("Charge",.15,"Possession")add("Shoot",.4)end
   notify("Combo ready. Set your key below.")
  end})
  local tech=advanced(basicTech)
  local actionName,delay,timeout,conditionName="Flick",.1,1,"Always"
  tech:Dropdown({Name="Action",Flag="PrivateAction",Default=actionName,Items={"Flick","Jump","Charge","Shoot","Dribble","Wait","Turn left","Turn right"},Callback=function(v)actionName=v end})
  basicTech:Toggle({Name="Mirror sequence",Flag="PrivateMirrorTech",Default=false,Callback=function(v)editor.MirrorTech=v end})
  tech:Slider({Name="Delay",Flag="PrivateDelay",Default=.1,Min=0,Max=3,Decimals=.01,Callback=function(v)delay=v end})
  tech:Dropdown({Name="Condition",Flag="PrivateCondition",Default="Always",Items={"Always","Possession","Loose ball","Airborne","Grounded"},Callback=function(v)conditionName=v end})
  tech:Slider({Name="Condition timeout",Flag="PrivateTimeout",Default=1,Min=.1,Max=5,Decimals=.1,Callback=function(v)timeout=v end})
  tech:Slider({Name="Selected action",Flag="PrivateActionIndex",Default=1,Min=1,Max=128,Decimals=1,Callback=function(v)selectedAction=v end})
  tech:Button({Name="Add action",Callback=function()if #editor.Actions<128 then table.insert(editor.Actions,{Action=actionName,Delay=delay,Condition=conditionName,Timeout=timeout})notify("Added "..actionName.." / "..#editor.Actions)end end})
  tech:Button({Name="Update selected action",Callback=function()if editor.Actions[selectedAction]then editor.Actions[selectedAction]={Action=actionName,Delay=delay,Condition=conditionName,Timeout=timeout}end end})
  tech:Button({Name="Remove selected action",Callback=function()if editor.Actions[selectedAction]then table.remove(editor.Actions,selectedAction)end end})
  tech:Button({Name="Move action earlier",Callback=function()local i=selectedAction if i>1 and editor.Actions[i]then editor.Actions[i],editor.Actions[i-1]=editor.Actions[i-1],editor.Actions[i]selectedAction-=1 end end})
  tech:Button({Name="Move action later",Callback=function()local i=selectedAction if editor.Actions[i+1]then editor.Actions[i],editor.Actions[i+1]=editor.Actions[i+1],editor.Actions[i]selectedAction+=1 end end})
  local bind=basicTech:Toggle({Name="Play combo",Flag="PrivateRun",Default=false,Callback=function(v)if v then start()end end})
  bind:GetBind({Flag="PrivateTechKey",Default=Enum.KeyCode.Backspace,Mode="Hold",Callback=function(v)if v then start()end end})
  basicTech:Button({Name="Stop tech",Callback=stop})
  basicTech:Toggle({Name="Record my combo",Flag="PrivateRecord",Default=false,Callback=function(v)recording=v recordStart=os.clock()if v then stop()table.clear(editor.Actions)table.clear(samples)end end})
  basicTech:Button({Name="Watch my recording",Callback=previewGhost})
  local feint=page:Section({Name="Custom feint",Side=2})
  feint:Dropdown({Name="Choose a feint",Flag="PrivateFeintPreset",Default="My points",Items={"My points","Left then right","Right then left","Low then high"},Callback=function(value)
   local presets={
    ["Left then right"]={{X=-.8,Y=.4,Move=.25,Pause=.1},{X=.8,Y=.4,Move=.12,Pause=0}},
    ["Right then left"]={{X=.8,Y=.4,Move=.25,Pause=.1},{X=-.8,Y=.4,Move=.12,Pause=0}},
    ["Low then high"]={{X=.6,Y=.15,Move=.25,Pause=.1},{X=.6,Y=.8,Move=.12,Pause=0}}}
   if presets[value]then editor.Points=clone(presets[value])session=nil redraw()end
  end})
  feint:Toggle({Name="Custom feint",Flag="PrivateFeint",Default=false,Callback=function(v)editor.Enabled=v session=nil end})
  feint:Button({Name="Draw my feint",Callback=function()frame.Visible=true redraw()end})
  feint:Toggle({Name="Mirror feint",Flag="PrivateMirror",Default=false,Callback=function(v)editor.Mirror=v session=nil end})
  feint:Slider({Name="Shot curve",Flag="PrivateCurve",Default=0,Min=-1,Max=1,Decimals=.05,Callback=function(v)editor.Curve=v end})
  feint:Toggle({Name="Mix saved feints",Flag="PrivateRandomize",Default=false,Callback=function(v)editor.Randomize=v end})
  local pool=advanced(feint)
  pool:Slider({Name="Pattern weight",Flag="PrivateWeight",Default=1,Min=1,Max=100,Decimals=1,Callback=function(v)editor.Weight=v end})
  feint:Button({Name="Add pattern to pool",Callback=function()if #editor.Patterns<24 then table.insert(editor.Patterns,{Points=clone(editor.Points),Curve=editor.Curve,Mirror=editor.Mirror,Weight=editor.Weight,Enabled=true})notify("Pattern "..#editor.Patterns.." added")end end})
  pool:Slider({Name="Selected pattern",Flag="PrivatePattern",Default=1,Min=1,Max=24,Decimals=1,Callback=function(v)selectedPattern=v end})
  pool:Button({Name="Enable / disable selected pattern",Callback=function()local p=editor.Patterns[selectedPattern]if p then p.Enabled=not p.Enabled end end})
  pool:Button({Name="Remove selected pattern",Callback=function()if editor.Patterns[selectedPattern]then table.remove(editor.Patterns,selectedPattern)end end})
  feint:Button({Name="Save private presets",Callback=function()local ok,err=pcall(save)if not ok then notify(tostring(err))end end})
  feint:Button({Name="Load private presets",Callback=function()local ok,err=pcall(load)if not ok then notify(tostring(err))end redraw()end})
  basicTech:Toggle({Name="Advanced editing",Flag="PrivateAdvanced",Default=false,Callback=function(value)
   for _,control in ipairs(advancedControls)do if control.SetVisibility then control:SetVisibility(value)end end
  end})
  local shots=page:Section({Name="Shooting preview",Side=2})
  shots:Toggle({Name="Goalkeeper-aware targeting",Flag="PrivateKeeper",Default=false,Callback=function(v)ctx.Set("ShotAimbot",v)ctx.Set("ShotPlacement","Auto")end})
  shots:Toggle({Name="Shot target preview",Flag="PrivateTarget",Default=false,Callback=function(v)editor.Preview=v end})
  shots:Toggle({Name="Estimated trajectory",Flag="PrivatePath",Default=false,Callback=function(v)editor.PathPreview=v end})
 end
 ctx.Connect(run.Heartbeat,function()
  if not ctx.State.Alive then return end
  local now=os.clock()
  if ownedJump then
   local ch=player.Character local h=ch and ch:FindFirstChildOfClass("Humanoid")
   if player.Character~=jumpCharacter or(h and(not ctx.Modules.CharacterControllers.IsGrounded(ch,h)or now-jumpAt>.6))then pcall(releaseJump)end
  end
  updateGoalView()
  if recording and #samples<1800 and(now-(editor.SampleAt or 0))>.05 then
   editor.SampleAt=now local ch=player.Character
   if ch then local poses={}for _,part in ipairs(ch:GetChildren())do if part:IsA("BasePart")then poses[part.Name]=part.CFrame end end table.insert(samples,{At=now,Poses=poses})end
  end
  if ghost and ghostTrack then
   local elapsed=now-ghostStart local base=ghostTrack[1].At local chosen=ghostTrack[1]
   for _,sample in ipairs(ghostTrack)do if sample.At-base<=elapsed then chosen=sample else break end end
   for name,cf in pairs(chosen.Poses)do local part=ghost:FindFirstChild(name)if part and part:IsA("BasePart")then part.CFrame=cf end end
   if elapsed>ghostTrack[#ghostTrack].At-base then clearGhost()end
  end
  local target=(editor.Preview or editor.PathPreview)and(editor.Enabled and editor.LastTarget or ctx.Target())or nil
  marker.Transparency=editor.Preview and target and .15 or 1 if target then marker.Position=target end
  if now-(editor.PathAt or -100)>(input.TouchEnabled and .25 or .15)then
   editor.PathAt=now
   local points=editor.PathPreview and own()and ctx.Modules.ClientShoot.IsCharging()and target and ctx.Predict(target)or {}
   for i=1,16 do
    local part=trails[i]
    if not part and #points>1 then part=create("Part",{Name="AxisPrivateTrajectory",Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,Material=Enum.Material.Neon,Color=Color3.fromRGB(51,145,255),Transparency=1},workspace.CurrentCamera)trails[i]=part end
    local a,b=points[i],points[i+1]
    if part then if a and b and(b-a).Magnitude>.001 then part.Size=Vector3.new(.06,.06,(b-a).Magnitude)part.CFrame=CFrame.lookAt((a+b)*.5,b)part.Transparency=.2 else part.Transparency=1 end end
   end
  end
  if not ctx.Modules.ClientShoot.IsCharging()then session=nil end
  if active then
   if not ctx.CanAct()or now-active.At>30 then stop()return end
   local a=active.Actions[active.Index]if not a then active=nil if ownedJump then pcall(releaseJump)end return end
   active.Waiting=active.Waiting or now
   if now-active.Waiting>=a.Delay then
    if condition(a.Condition)then
     local ok,done=pcall(perform,a)
     if not ok or done==false then notify("Tech stopped at action "..active.Index)stop()return end
     if done==nil then
      if now-active.Waiting>a.Delay+(a.Timeout or 1.5)then notify("Jump did not become available")stop()end
      return
     end
     active.Index+=1 active.Waiting=now
    elseif now-active.Waiting>a.Delay+(a.Timeout or 1)then notify("Tech condition timed out")stop()end
   end
  end
 end)
 function editor.Cleanup()
  stop()clearGhost()for _,part in ipairs(trails)do part:Destroy()end marker:Destroy()gui:Destroy()

 end
 editor.Validate=validate editor.Start=start editor.Stop=stop editor.ChoosePattern=choosePattern
 return editor
end


]====],
FieldTracking=[====[
return function(modules)
    local tracker={}
    local function finite(value)
        return type(value)=="number"and value==value and math.abs(value)<math.huge
    end
    local function vector(value)
        return typeof(value)=="Vector3"and finite(value.X)and finite(value.Y)and finite(value.Z)
    end
    function tracker.Read(ahead)
        local id=modules.Renderer.GetMatchBallId()
        if id==nil or modules.Renderer.GetOwnedUserId()~=nil then return nil end
        local raw,boundary=modules.Renderer.GetAuthoritativeMovementState()
        if not raw or not boundary then return nil end
        local now=modules.Clock.GetSmoothedServerTime()
        if not finite(now)then return nil end
        local ok,current=pcall(modules.Physics.GetStateAtTime,raw,now+(ahead or 0),boundary)
        if not ok then return nil,tostring(current)end
        if not current or not vector(current.Position)or not vector(current.Velocity)then return nil end
        if modules.Renderer.GetMatchBallId()~=id or modules.Renderer.GetOwnedUserId()~=nil then return nil end
        return {Id=id,Raw=raw,State=current,Boundary=boundary,Time=now,Flight=raw.FlightStartedAt or raw.StartedAt}
    end
    function tracker.Clear(state)
        table.clear(state.Points)table.clear(state.Bounces)
        state.BallState=nil state.Boundary=nil state.BallTime=nil state.Landing=nil
        state.Crossing=nil state.NextPathAt=nil state.FieldBallId=nil state.FieldBallFlight=nil
        state.MagnetDirection=nil
    end
    function tracker.Update(state,config,mobile)
        if not(config.FlightPath or config.LandingMarker or config.BallMagnet)then tracker.Clear(state)return end
        local sample,err=tracker.Read()
        if not sample then
            tracker.Clear(state)
            state.Errors["field ball tracking"]=err
            return
        end
        state.Errors["field ball tracking"]=nil
        local changed=state.FieldBallId~=sample.Id or state.FieldBallFlight~=sample.Flight
            or state.Boundary~=sample.Boundary
        if changed then tracker.Clear(state)end
        state.FieldBallId=sample.Id state.FieldBallFlight=sample.Flight
        state.BallState=sample.State state.Boundary=sample.Boundary state.BallTime=sample.Time
        local seconds=tonumber(config.FlightPathSeconds)or 3
        if not finite(seconds)then seconds=3 end
        seconds=math.clamp(seconds,.1,10)
        local now=os.clock()
        local refresh=changed or state.PathEnabled~=config.FlightPath or state.PathSeconds~=seconds
            or state.LandingEnabled~=config.LandingMarker or now>=(state.NextPathAt or 0)
        if not config.FlightPath then table.clear(state.Points)table.clear(state.Bounces)end
        if not config.LandingMarker then state.Landing=nil end
        if not refresh then return end
        if config.FlightPath then
            table.clear(state.Points)table.clear(state.Bounces)
            state.Points[1]=sample.State.Position
            local previous=sample.State
            local step=math.max(mobile and .1 or .06,seconds/(mobile and 40 or 72))
            for i=1,math.ceil(seconds/step)do
                local ok,nextState=pcall(modules.Physics.GetStateAtTime,previous,sample.Time+math.min(i*step,seconds),sample.Boundary)
                if not ok or not nextState or not vector(nextState.Position)or not vector(nextState.Velocity)then break end
                state.Points[#state.Points+1]=nextState.Position
                if previous.Velocity.Y<-.5 and nextState.Velocity.Y>.5 then state.Bounces[#state.Bounces+1]=nextState.Position end
                previous=nextState
                if nextState.Mode=="Resting"then break end
            end
        end
        if config.LandingMarker then
            local ok,landing=pcall(modules.Physics.GetLanding,sample.State,sample.Boundary,sample.Time,seconds)
            state.Landing=ok and landing and vector(landing.Position)and finite(landing.Time)and landing or nil
        end
        state.NextPathAt=now+(mobile and .15 or .1)
        state.PathEnabled=config.FlightPath state.PathSeconds=seconds state.LandingEnabled=config.LandingMarker
    end
    return tracker
end

]====],
FieldRules=[====[
local rules={}
function rules.Reachable(distance,speed,seconds,latency,radius)
    local available=math.max(0,seconds-math.clamp(latency or 0,0,.3)-.04)
    return distance<=math.max(0,speed)*available+(radius or 0)
end
function rules.MovingAway(distance,futureDistance,radialVelocity,touching)
    return not touching and radialVelocity>0 and futureDistance>distance+.5
end
function rules.CurveScale(distance)
    local t=math.clamp((distance-10)/35,0,1)
    return t*t*(3-2*t)
end
function rules.Dock(width,height,size,x,y,count)
    local scale=math.clamp(size or 1,.65,1.5)
    local button=math.min(61*scale,(math.max(width,160)-16)/math.max(1,count))
    local w=math.min(width,button*count+4*math.max(0,count-1)+12)
    local h=34*scale+8
    return w,h,math.clamp(x or .98,0,1)*math.max(0,width-w),math.clamp(y or .12,0,1)*math.max(0,height-h),math.max(24,button-2),34*scale
end
return rules

]====],
FastUI=[====[
return function(source)
    local first=source:find("            function Page:Turn(Bool)",1,true)
    local last=first and source:find('            Items["Inactive"]:Connect("MouseButton1Down"',first,true)
    if not first or not last then return source end
    local replacement=[==[
            function Page:Turn(Bool)
                if self.Active==Bool and Items["Page"].Instance.Visible==Bool then return end
                self.Active=Bool
                local page=Items["Page"].Instance
                page.Parent=self.Window.Items["Content"].Instance
                page.Position=UDim2New(0,0,0,0)
                page.Visible=Bool
                Items["Inactive"].Instance.BackgroundTransparency=Bool and .25 or 1
                if Bool and not self.AxisPositioned then
                    self.AxisPositioned=true
                    task.defer(function()
                        local count=0
                        for _,section in pairs(self.Sections)do
                            for _,element in pairs(section.Elements)do
                                if Library.Unloaded then return end
                                element:RefreshPosition(true)
                                count+=1
                                if count%8==0 then task.wait()end
                            end
                        end
                    end)
                end
            end

]==]
    return source:sub(1,first-1)..replacement..source:sub(last)
end

]====],
    FeintStyles=[==[
return function(context)
    local config,state=context.Config,context.State
    local random=context.Random
    local styles={}
    local prepared,session
    local modes={"Legit","Blatant","Semi Legit","Wall Flick","Pass Feint"}
    local flags={Legit="FeintPoolLegit",Blatant="FeintPoolBlatant",["Semi Legit"]="FeintPoolSemiLegit",
        ["Wall Flick"]="FeintPoolWall",["Pass Feint"]="FeintPoolPass"}
    local function validVector(value)
        return typeof(value)=="Vector3"and value.X==value.X and value.Y==value.Y and value.Z==value.Z
            and value.Magnitude<1e6
    end
    local function pickTeammate(root,mouth)
        local side=(root.Position-mouth.PlanePosition):Dot(mouth.Lateral)
        local best,score
        for _,actor in ipairs(state.Actors or {})do
            if actor.Friendly and actor.UserId~=context.Player.UserId and actor.Root.Parent and actor.Character.Parent
                and not actor.Character:GetAttribute("Ragdolled")then
                local delta=actor.Root.Position-root.Position
                local distance=delta.Magnitude
                if distance>=7 and distance<=math.max(30,config.PassRange or 100)then
                    local lateral=(actor.Root.Position-mouth.PlanePosition):Dot(mouth.Lateral)
                    local opposite=side*lateral<0 and 1 or 0
                    local forward=(actor.Root.Position-root.Position):Dot(-mouth.Forward)
                    local value=opposite*50+math.min(math.abs(lateral-side),45)*.5-distance*.08+math.clamp(forward,-25,25)*.1
                    if not score or value>score then best,score=actor,value end
                end
            end
        end
        return best
    end
    function styles.Clear()
        prepared,session=nil,nil
        state.ActiveFeintMode=nil state.FeintStyleTarget=nil state.FeintStyleTeammate=nil
    end
    function styles.Prepare()
        prepared,session=nil,nil
        state.FeintStyleTarget=nil state.FeintStyleTeammate=nil state.ActiveFeintMode=nil
        local root=context.Root()
        local goal=context.Goal()
        local mouth=goal and context.Mouth(goal)
        if not root or not mouth then return nil end
        local teammate=pickTeammate(root,mouth)
        local available={}
        if config.FeintRandomizer then
            for _,mode in ipairs(modes)do
                if config[flags[mode]]and(mode~="Pass Feint"or teammate)then available[#available+1]=mode end
            end
        else
            for _,mode in ipairs(modes)do
                if config.FeintMode==mode and(mode~="Pass Feint"or teammate)then available[1]=mode break end
            end
        end
        if #available==0 then return nil end
        local mode=available[random:NextInteger(1,#available)]
        prepared={Mode=mode,Goal=goal,Mouth=mouth,Teammate=mode=="Pass Feint"and teammate or nil}
        return mode
    end
    function styles.Begin()
        if not prepared and not styles.Prepare()then return nil end
        local plan=prepared prepared=nil
        session=plan
        plan.Lead=math.clamp(context.Lead and context.Lead()or 0,0,.2)
        state.ActiveFeintMode=plan.Mode
        if plan.Mode=="Legit"or plan.Mode=="Blatant"then return plan.Mode end
        local root=context.Root()
        if not root then styles.Clear()return nil end
        local mouth=plan.Mouth
        local target=state.FeintRealTarget or state.ShotTarget
        if not validVector(target)then styles.Clear()return nil end
        target=context.SafeTarget(target,mouth)
        local fake
        if plan.Mode=="Wall Flick"then
            local lateral=(root.Position-mouth.PlanePosition):Dot(mouth.Lateral)
            if math.abs(lateral)<.1 then lateral=(target-mouth.PlanePosition):Dot(mouth.Lateral)end
            local side=lateral>=0 and 1 or -1
            local width=math.max(0,mouth.HalfWidth-context.Clearance())
            target=context.SafeTarget(Vector3.new(mouth.PlanePosition.X,target.Y,mouth.PlanePosition.Z)+mouth.Lateral*side*width*.85,mouth)
            local depth=math.abs((root.Position-mouth.PlanePosition):Dot(mouth.Forward))
            fake=mouth.PlanePosition+mouth.Lateral*side*(mouth.HalfWidth+math.max(10,mouth.HalfWidth*.65))
                +mouth.Forward*math.clamp(depth*.15,5,20)
            fake=Vector3.new(fake.X,math.clamp(root.Position.Y+1,mouth.BottomY+1,mouth.TopY),fake.Z)
            if context.WallTarget then fake=context.WallTarget(root,fake)or fake end
            local wallSide=(fake-mouth.PlanePosition):Dot(mouth.Lateral)
            if math.abs(wallSide)>.1 then side=wallSide>=0 and 1 or -1 end
            target=context.SafeTarget(Vector3.new(mouth.PlanePosition.X,target.Y,mouth.PlanePosition.Z)+mouth.Lateral*side*width*.85,mouth)
            plan.Side=side
        elseif plan.Mode=="Pass Feint"then
            local actor=plan.Teammate
            if not actor or not actor.Root.Parent or not actor.Character.Parent then styles.Clear()return nil end
            local lead=plan.Lead
            fake=actor.Root.Position+actor.Root.AssemblyLinearVelocity*math.min(lead+.08,.28)
            state.FeintStyleTeammate=actor.UserId
        else
            local lateral=(target-mouth.PlanePosition):Dot(mouth.Lateral)
            local side=lateral>=0 and -1 or 1
            local width=math.max(0,mouth.HalfWidth-context.Clearance())
            fake=context.SafeTarget(Vector3.new(mouth.PlanePosition.X,target.Y,mouth.PlanePosition.Z)
                +mouth.Lateral*side*math.max(width*.7,math.abs(lateral)*.7),mouth)
        end
        plan.Target,plan.Fake=target,fake
        state.FeintRealTarget=target state.FeintStyleTarget=target
        return plan.Mode
    end
    local function smooth(t)t=math.clamp(t,0,1)return t*t*(3-2*t)end
    local function blend(a,b,t)
        local yawA,yawB=math.atan2(a.X,-a.Z),math.atan2(b.X,-b.Z)
        local difference=(yawB-yawA+math.pi)%(2*math.pi)-math.pi
        local pitchA=math.asin(math.clamp(a.Y,-1,1))
        local pitchB=math.asin(math.clamp(b.Y,-1,1))
        local yaw=yawA+difference*t
        local pitch=pitchA+(pitchB-pitchA)*t
        local c=math.cos(pitch)
        return Vector3.new(math.sin(yaw)*c,math.sin(pitch),-math.cos(yaw)*c)
    end
    function styles.Aim(original)
        local plan=session
        if not plan or not plan.Fake or state.FeintCommitted or not state.FeintActive then return nil end
        local root=context.Root()
        if not root or not original or not validVector(original.Direction)then return nil end
        if plan.Teammate and(not plan.Teammate.Root.Parent or not plan.Teammate.Character.Parent)then
            state.FeintActive=false state.FeintHoldUntil=nil styles.Clear()return nil
        end
        if not plan.RealAim then
            if plan.SolveAttempted then return nil end
            plan.SolveAttempted=true
            local final=context.Solve(plan.Target,original)
            if not final or not validVector(final.Direction)then
                state.FeintActive=false state.FeintHoldUntil=nil styles.Clear()return nil
            end
            plan.RealAim=table.clone(final)
            plan.Initial=original.Direction.Unit
            local fakeAim
            if plan.Mode=="Semi Legit"then fakeAim=context.Solve(plan.Fake,original)end
            local origin=validVector(original.Origin)and original.Origin or root.Position
            local delta=plan.Fake-origin
            plan.FakeDirection=fakeAim and fakeAim.Direction or(delta.Magnitude>.01 and delta.Unit or plan.Initial)
            if not validVector(plan.FakeDirection)then return nil end
        end
        local duration=math.max(.06,state.FeintDuration or .27)
        local lead=plan.Lead
        local flickSeconds=math.clamp(.085+lead*.3,.075,.16)
        local flickShare=math.clamp(flickSeconds/duration,.12,.42)
        local flickAt=1-flickShare
        local entryEnd=math.min(flickAt-.05,plan.Mode=="Semi Legit"and .6 or .36)
        entryEnd=math.max(.15,entryEnd)
        local progress=math.clamp((os.clock()-(state.FeintStartedAt or 0))/duration,0,1)
        local direction
        if progress<entryEnd then direction=blend(plan.Initial,plan.FakeDirection,smooth(progress/entryEnd))
        elseif progress<flickAt then direction=plan.FakeDirection
        else direction=blend(plan.FakeDirection,plan.RealAim.Direction,smooth((progress-flickAt)/(1-flickAt)))end
        local result=table.clone(plan.RealAim)
        result.Origin=validVector(original.Origin)and original.Origin or result.Origin
        result.Direction=direction result.TargetPosition=nil result.ClientHit=nil
        result.CameraCFrame=CFrame.lookAt(result.Origin,result.Origin+direction)
        return result
    end
    function styles.Target()return session and session.Target end
    return styles
end
]==],
    Latency=[==[
return function(context)
    local config,state,modules=context.Config,context.State,context.Modules
    local timing={}
    local nextSample=0
    local average,jitter,frame=0,0,1/60
    local initialized=false
    local function number(value)return type(value)=="number"and value==value and value>=0 and value<10 end
    function timing.Update(dt)
        if number(dt)then frame=frame*.85+math.clamp(dt,1/240,.15)*.15 end
        if os.clock()<nextSample then return end
        nextSample=os.clock()+.5
        local ok,value=pcall(modules.CommandTime.GetPlayerMeasuredOneWaySeconds,context.Player)
        if not ok or not number(value)then
            local measured,ping=pcall(context.Player.GetNetworkPing,context.Player)
            value=measured and number(ping)and ping*.5 or 0
        end
        value=math.clamp(value,0,.5)
        if not initialized then average=value initialized=true
        else jitter=jitter*.75+math.abs(value-average)*.25 average=average*.65+value*.35 end
        state.Latency={OneWay=average,Jitter=jitter,Frame=frame}
    end
    function timing.Lead(kind)
        if not config.PingCompensation then return 0 end
        local cap=kind=="volley"and .2 or .125
        return math.clamp(average+math.min(jitter,.04)+math.min(frame*.5,.025),0,cap)
    end
    function timing.Display(character)
        local ok,value=pcall(modules.CharacterMotion.GetDisplayDelaySeconds,character)
        return ok and number(value)and math.clamp(value,0,.2)or 0
    end
    function timing.Window()return math.clamp(.1+timing.Lead()+math.min(frame,.05),.1,.3)end
    timing.Update(1/60)
    return timing
end
]==],
    Spin=[==[
return function(context)
    local config,state,modules=context.Config,context.State,context.Modules
    local player=context.Player
    local spin={}
    local session
    local lockName="AxisSpinShot"
    local previousRank=modules.AimFacing.LockPriorities[lockName]
    modules.AimFacing.LockPriorities[lockName]=4
    local function flat(value)
        if typeof(value)~="Vector3"then return nil end
        local v=Vector3.new(value.X,0,value.Z)
        return v.Magnitude>.001 and v.Unit or nil
    end
    local function pose(direction)
        local root=context.Root()
        if not root or not direction then return end
        modules.TurnControl.LockAutoRotate(lockName,direction)
        local manager=player.Character:FindFirstChildOfClass("ControllerManager")
        if manager then manager.FacingDirection=direction end
        root.CFrame=CFrame.lookAt(root.Position,root.Position+direction)
    end
    function spin.Clear()
        session=nil
        state.SpinShotTarget=nil state.SpinShotActive=nil state.SpinShotArmed=nil
        pcall(modules.TurnControl.ReleaseAutoRotate,lockName)
    end
    function spin.Begin(aim)
        spin.Clear()
        if not config.SpinShot or not context.CanAct()or context.IsGoalkeeper()
            or state.AutoKickTarget or state.MagnetSteal then return end
        local root=context.Root()
        if not root then return end
        local target=context.Target()
        local direction
        if typeof(target)=="Vector3"then direction=flat(target-root.Position)end
        local rayDirection
        if type(aim)=="table"or typeof(aim)=="Ray"then rayDirection=aim.Direction end
        direction=direction or flat(rayDirection)or flat(root.CFrame.LookVector)
        if not direction then return end
        local degrees=({["90\194\176"]=90,["180\194\176"]=180,["360\194\176"]=360})[config.SpinShotTurn]or 360
        session={Character=player.Character,Started=os.clock(),Direction=direction,Ray=rayDirection,
            Target=target,Angle=math.rad(degrees),Duration=(degrees==360 and .2 or degrees==180 and .16 or .12)/math.clamp(tonumber(config.SpinShotSpeed)or 1,.25,4)}
        state.SpinShotArmed=true
    end
    function spin.LineShown()
        local current=session
        if not current or current.LineAt then return end
        local now=os.clock()
        current.LineAt=now
        local constants=modules.KickPowerups.GetChargeConstants(player.Character,modules.KickCore.Constants)
        local finishAt=current.Started+math.max(.08,constants.MaximumChargeSeconds-(constants.AimLockSeconds or .1))
        current.Duration=math.min(current.Duration,math.max(.04,finishAt-now-.015))
        current.SpinAt=math.max(now,finishAt-current.Duration-.015)
        local target=context.Target()
        if typeof(target)=="Vector3"then
            current.Target=target
            local root=context.Root()
            if root then current.Direction=flat(target-root.Position)or current.Direction end
        end
        state.SpinShotTarget=current.Target
    end
    function spin.AttachPreview(patch)
        local function find(fn)
            if type(fn)~="function"then return end
            for _,value in pairs(debug.getupvalues(fn))do
                if type(value)=="table"and type(value.Update)=="function"and type(value.Stop)=="function"
                    and type(value.SetAimLock)=="function"and type(value.Commit)=="function"then return value end
            end
        end
        local preview=find(modules.ClientShoot.UpdateChargePath)
        if not preview then
            for _,value in pairs(debug.getupvalues(modules.ClientShoot.UpdateChargePath))do
                if type(value)=="function"then preview=find(value)if preview then break end end
            end
        end
        if not preview then state.Errors["spin preview"]="Local charge preview unavailable"return false end
        patch(preview,"Update",function(original)
            return function(...)
                local result=table.pack(original(...))
                spin.LineShown()
                return table.unpack(result,1,result.n)
            end
        end)
        return true
    end
    function spin.PreviewAim(original)
        local current=session
        if not current or not current.LineAt or current.Done or type(original)~="table"then return nil end
        local alpha=math.clamp((os.clock()-current.SpinAt)/current.Duration,0,1)
        if alpha>=1 then current.Done=true return nil end
        local base=current.Ray or original.Direction
        if typeof(base)~="Vector3"or base.Magnitude<.001 then return nil end
        local angle=-current.Angle*(1-alpha)
        local c,s=math.cos(angle),math.sin(angle)
        local direction=Vector3.new(base.X*c+base.Z*s,base.Y,-base.X*s+base.Z*c).Unit
        local result=table.clone(original)
        result.Direction=direction result.TargetPosition=nil result.ClientHit=nil
        if typeof(result.Origin)=="Vector3"then result.CameraCFrame=CFrame.lookAt(result.Origin,result.Origin+direction)end
        return result
    end
    function spin.Aim(original)
        if not session or type(original)~="table"then return original end
        local direction=session.Ray
        if typeof(session.Target)=="Vector3"and typeof(original.Origin)=="Vector3"then
            local delta=session.Target-original.Origin
            if delta.Magnitude>.001 then direction=delta.Unit end
        end
        if typeof(direction)~="Vector3"then return original end
        local result=table.clone(original)
        result.Direction=direction
        if typeof(result.Origin)=="Vector3"then result.CameraCFrame=CFrame.lookAt(result.Origin,result.Origin+direction)end
        return result
    end
    function spin.Finish()
        if session and session.LineAt then session.Done=true pose(session.Direction)end
    end
    function spin.Step()
        local current=session
        if not current then return end
        if not config.SpinShot or not state.Alive or player.Character~=current.Character or not context.CanAct()
            or not modules.ClientShoot.IsCharging()or current.Character:GetAttribute("Ragdolled")
            or modules.Tackle.IsSlideTackling()or os.clock()-current.Started>8 then spin.Clear()return end
        if not current.LineAt or os.clock()<current.SpinAt then return end
        state.SpinShotActive=true
        if current.Done then pose(current.Direction)return end
        local alpha=math.clamp((os.clock()-current.SpinAt)/current.Duration,0,1)
        local angle=-current.Angle*(1-alpha)
        local c,s=math.cos(angle),math.sin(angle)
        local d=current.Direction
        pose(Vector3.new(d.X*c+d.Z*s,0,-d.X*s+d.Z*c))
        if alpha>=1 then current.Done=true end
    end
    function spin.Cleanup()
        spin.Clear()
        if modules.AimFacing.LockPriorities[lockName]==4 then modules.AimFacing.LockPriorities[lockName]=previousRank end
    end
    return spin
end
]==],
    Tech=[==[
return function(context)
    local config,state,modules=context.Config,context.State,context.Modules
    local player=context.Player
    local tech={}
    local active
    local nextAttempt=0
    local function physicalJumpDown()
        local input=context.Input
        if not input then return false end
        for _,event in ipairs(input:GetKeysPressed())do
            if modules.Keybinds.Matches("Jump",event)then return true end
        end
        for _,pad in ipairs(input:GetConnectedGamepads())do
            for _,event in ipairs(input:GetGamepadState(pad))do
                if event.UserInputState==Enum.UserInputState.Begin and modules.Keybinds.Matches("Jump",event)then return true end
            end
        end
        local binding=modules.Keybinds.Get("Jump")
        for _,kind in ipairs(binding.InputTypes or {})do
            if kind.Name:find("MouseButton",1,true)and input:IsMouseButtonPressed(kind)then return true end
        end
        return false
    end
    local function releaseSyntheticJump()
        if physicalJumpDown()then return false end
        modules.Movement.ReleaseJump()
        return true
    end
    local function clear(cancel)
        local session=active
        active=nil
        if session and session.JumpHeld then pcall(releaseSyntheticJump)end
        if session and session.Input and cancel and modules.ClientShoot.IsCharging()then
            pcall(modules.ClientShoot.CancelCharge)
        end
        state.FlickTechActive=nil state.FlickTechShot=nil state.FlickTechMove=nil
    end
    function tech.Cleanup()clear(true)end
    function tech.Begin()
        local now=os.clock()
        if active or now<nextAttempt or not config.FlickTech or not context.CanAct()or not context.OwnsBall()
            or context.IsGoalkeeper()or modules.ClientShoot.IsCharging()or modules.Pass.IsCharging()
            or modules.Tackle.IsSlideTackling()or modules.Controls.IsOnCooldown("RainbowFlick")
            or modules.Controls.IsOnCooldown("Kick")or not modules.Controls.IsRainbowFlickUnlocked()then return false end
        nextAttempt=now+.25
        if not state.NativeFlick then
            for _,callback in ipairs(getgc(true))do
                if type(callback)=="function"and debug.info(callback,"n")=="beginRainbowFlick"
                    and debug.info(callback,"s")=="ReplicatedStorage.Client.Gameplay.Gameplay"then
                    state.NativeFlick=callback break
                end
            end
        end
        if not state.NativeFlick then state.Errors["flick tech"]="Native flick action unavailable"return false end
        local ok,result=pcall(state.NativeFlick)
        if not ok then state.Errors["flick tech"]=tostring(result)return false end
        if result~=Enum.ContextActionResult.Sink or not modules.RainbowFlick.GetWindingUpUntil(player)then return false end
        context.Prepare()
        local followup=math.clamp(tonumber(config.FlickTechShotDelay)or 150,0,500)/1000
        local contactSeconds=modules.RainbowFlick.GetLaunchNoTouchSeconds(player.Character)
        local constants=modules.KickPowerups.GetChargeConstants(player.Character,modules.KickCore.Constants)
        local lifetime=modules.RainbowFlick.Constants.BallDetachSeconds+math.max(.25,contactSeconds-.06)
            +.75+followup+(constants.MaximumChargeSeconds or 1)+(constants.FullChargeGraceSeconds or 0)+.5
        active={Character=player.Character,JumpAt=now+modules.RainbowFlick.Constants.BallDetachSeconds+math.max(.25,contactSeconds-.06),ShotDelay=followup,
            Expires=now+math.max(2.2,lifetime),Stage="Jump"}
        state.FlickTechActive=true
        state.Errors["flick tech"]=nil state.Errors["flick tech jump"]=nil
        return true
    end
    function tech.Step()
        local session=active
        if not session then return end
        local now=os.clock()
        if not state.Alive or not config.FlickTech or not context.CanAct()
            or player.Character~=session.Character or now>session.Expires then clear(true)return end
        local owner=modules.Renderer.GetOwnedUserId()
        if owner and owner~=player.UserId then clear(true)return end
        local humanoid=session.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health<=0 then clear(true)return end
        if session.JumpHeld and now>=session.JumpReleaseAt then
            releaseSyntheticJump()
            session.JumpHeld=false
        end
        if session.Stage=="Jump"then
            if now<session.JumpAt then return end
            if physicalJumpDown()then return end
            if modules.Movement.Jump()then
                session.JumpHeld=true session.JumpReleaseAt=now+.2 session.Stage="Lift"session.JumpRequestedAt=now
            elseif now>session.JumpAt+.25 then state.Errors["flick tech jump"]="Native jump request rejected"clear(true)end
            return
        end
        if session.Stage=="Lift"then
            local root=humanoid.RootPart
            local grounded=modules.CharacterControllers.IsGrounded(session.Character,humanoid)
            if root and root.AssemblyLinearVelocity.Y>0 and not grounded then
                session.Stage="Air"session.JumpedAt=now
                session.Expires=math.max(session.Expires,now+session.ShotDelay+1)
            elseif now-session.JumpRequestedAt>.75 then
                state.Errors["flick tech jump"]="Jump did not launch"clear(true)
            end
            return
        end
        if session.Stage=="Air"then
            if now<session.JumpedAt+session.ShotDelay then return end
            if modules.CharacterControllers.IsLanded(session.Character,humanoid)then
                if now-session.JumpedAt>.25 then clear(true)end
                return
            end
            if modules.ClientShoot.IsCharging()or modules.Pass.IsCharging()then clear(false)return end
            local owns=context.OwnsBall()
            local evaluation=not owns and modules.Volley.GetEvaluation(session.Character)or nil
            if not owns and not evaluation then return end
            local input=modules.Controls.CreateInput("Kick")
            if not input then clear(true)return end
            state.FlickTechShot=true
            session.Input=input
            local ok,err=pcall(modules.ClientShoot.HandleInputBegan,input,false)
            if not ok then state.Errors["flick tech shot"]=tostring(err)clear(true)return end
            if modules.ClientShoot.IsCharging()then
                session.Stage="Shot"session.ShotAt=now
                local constants=modules.KickPowerups.GetChargeConstants(session.Character,modules.KickCore.Constants)
                session.Expires=math.max(session.Expires,now+(constants.MaximumChargeSeconds or 1)+(constants.FullChargeGraceSeconds or 0)+.5)

            else
                pcall(modules.ClientShoot.HandleInputEnded,input)
                session.Input=nil state.FlickTechShot=nil
            end
            return
        end
        if session.Stage=="Shot"then
            if not modules.ClientShoot.IsCharging()then clear(false)return end
            local constants=modules.KickPowerups.GetChargeConstants(session.Character,modules.KickCore.Constants)
            local full=(modules.ClientShoot.GetFullChargeProgress()or 0)>=1
            local landed=modules.CharacterControllers.IsLanded(session.Character,humanoid)
            local minimum=modules.KickCore.GetMinimumReleaseSeconds(constants)
            if full or now-session.ShotAt>=constants.MaximumChargeSeconds
                or(landed and now-session.ShotAt>=minimum)then
                local ok,err=pcall(modules.ClientShoot.HandleInputEnded,session.Input)
                if not ok then state.Errors["flick tech release"]=tostring(err)end
                clear(modules.ClientShoot.IsCharging())
                nextAttempt=now+.3
            end
        end
    end
    return tech
end
]==],
    Extensions=[==[
return function(context)
    local config,state,modules=context.Config,context.State,context.Modules
    local player=context.Player
    local extension={}
    local field_rules=assert(loadstring(context.FieldRules))()
    local charges=setmetatable({},{__mode="k"})
    local shots={}
    local activeKick
    local nextKick=0
    local catchUntil=0
    local nextCatch=0
    local nextPredict=0
    local catchTarget
    local lastFlight
    local function flat(v)
        local value=Vector3.new(v.X,0,v.Z)
        return value.Magnitude>.001 and value.Unit or nil
    end
    local function finite(v)
        return typeof(v)=="Vector3"and v.X==v.X and v.Y==v.Y and v.Z==v.Z and v.Magnitude<1e6
    end
    local function chargeConstants(character)
        return modules.KickPowerups.GetChargeConstants(character,modules.KickCore.Constants)
    end
    local function onEffect(kind,userId,passType,animation,seconds,aim,other,velocity,started)
        if type(userId)~="number"or userId==player.UserId then return end
        if kind=="KickChargeStarted"or kind=="KickChargeUpdated"then
            local time=workspace:GetServerTimeNow()
            shots[userId]={Start=type(velocity)=="number"and math.min(time,velocity)or time-math.max(0,type(seconds)=="number"and seconds or 0),At=time,PassType=passType}
        elseif kind=="KickReleased"then
            shots[userId]={Seconds=type(seconds)=="number"and seconds or 0,Released=workspace:GetServerTimeNow(),PassType=passType}
        elseif kind=="KickChargeCanceled"then shots[userId]=nil end
    end
    for _,name in ipairs({"TackleEffect","ActionPresentationUpdate"})do
        local ok,remote=pcall(modules.Remotes.Get,"Ball",name)
        if ok and remote and remote.OnClientEvent then context.Connect(remote.OnClientEvent,onEffect)end
    end
    if modules.ActionCharge and modules.ActionCharge.StateChanged then
        context.Connect(modules.ActionCharge.StateChanged.Event,function(character,active)
            if typeof(character)=="Instance"then charges[character]=active and workspace:GetServerTimeNow()or nil end
        end)
    end
    function extension.ChargedKickThreat(enemy,charging,lead)
        local now=workspace:GetServerTimeNow()
        local record=shots[enemy.UserId]
        if record and record.Released then
            return now-record.Released<=math.clamp(.12+(state.DribblePing or 0),.12,.25)
        end
        if record and record.Start and now-record.At<1 then charging=true end
        if not charging then charges[enemy.Character]=nil return false end
        local seen=charges[enemy.Character]
        if not seen then seen=now charges[enemy.Character]=seen end
        local elapsed=record and now-record.Start or now-seen
        local minimum=record and record.PassType=="Shot"and modules.KickCore.GetMinimumReleaseSeconds(chargeConstants(enemy.Character))or .08
        return elapsed+math.min(config.PingCompensation and(tonumber(lead)or 0)or 0,.08)>=minimum
    end
    local function clearKick(cancel)
        local owned=activeKick
        if cancel and(owned or state.AutoKickInput)then pcall(modules.ClientShoot.CancelCharge)end
        activeKick=nil
        state.AutoKickTarget=nil state.AutoKickStarting=nil state.AutoKickInput=nil
        pcall(modules.TurnControl.ReleaseAutoRotate,"AxisAutoKick")
    end
    local function clearCatch()
        catchTarget=nil catchUntil=0 state.CatchDirection=nil state.CatchTarget=nil
        pcall(modules.Movement.ClearMultiplier,"AxisBallCatch")
    end
    function extension.Suspend()clearKick(true)clearCatch()end
    function extension.Reset()
        clearKick(true)clearCatch()
        table.clear(charges)table.clear(shots)
        lastFlight=nil nextPredict=0
    end
    function extension.ConfigChanged(key,value)
        if key=="AutoKick"and not value then clearKick(true)end
        if key=="CatchBall"and not value then clearCatch()end
        if key=="AutoDribble"and not value then table.clear(charges)end
    end
    local function kickTarget(root)
        local nearest,distance
        local range=math.clamp(config.AutoKickRange,2,9)
        local box=modules.Hitboxes.Kick
        local grown={Size=box.Size+Vector3.new(1.25,4,1.25),CFrameOffset=box.CFrameOffset,Shape=box.Shape}
        for _,actor in ipairs(state.Actors)do
            if not actor.Friendly and actor.Root.Parent and actor.Character.Parent
                and not actor.Character:GetAttribute("Ragdolled")and not actor.Character:GetAttribute("Dribbling")then
                local offset=actor.Root.Position-root.Position
                local d=offset.Magnitude
                local direction=flat(offset)
                if d<=range and(not distance or d<distance)and direction then
                    local frame={CFrame=CFrame.lookAt(root.Position,root.Position+direction)}
                    local predicted=actor.Root.Position+actor.Root.AssemblyLinearVelocity*.08
                    if modules.Hitboxes.ContainsPoint(frame,grown,predicted)then
                        nearest=actor distance=d
                    end
                end
            end
        end
        return nearest
    end
    local function kickStep(root,hasBall,now)
        if activeKick then
            local enemy=activeKick.Enemy
            if not config.AutoKick or hasBall or not enemy.Root.Parent or not enemy.Character.Parent
                or enemy.Friendly or enemy.Character:GetAttribute("Ragdolled")or enemy.Character:GetAttribute("Dribbling")
                or(enemy.Root.Position-root.Position).Magnitude>math.clamp(config.AutoKickRange,2,9)+.5 then
                clearKick(true)return false
            end
            if not modules.ClientShoot.IsCharging()then clearKick(false)return false end
            local target=kickTarget(root)
            if not target or target.UserId~=enemy.UserId then clearKick(true)return false end
            state.AutoKickTarget=enemy.Root.Position+enemy.Root.AssemblyLinearVelocity*.05
            local direction=flat(state.AutoKickTarget-root.Position)
            if direction then modules.TurnControl.LockAutoRotate("AxisAutoKick",direction)end
            if activeKick.ReleasedAt then
                if now-activeKick.ReleasedAt>.6 then clearKick(true)nextKick=now+.8 end
                return true
            end
            if now>=activeKick.ReleaseAt then
                local input=activeKick.Input
                local ok,err=pcall(modules.ClientShoot.HandleInputEnded,input)
                if not ok then state.Errors["auto kick release"]=tostring(err)end
                if not ok then clearKick(true)
                elseif modules.ClientShoot.IsCharging()then activeKick.ReleasedAt=now
                else clearKick(false)end
                nextKick=now+.8
            end
            return true
        end
        if not config.AutoKick or hasBall or now<nextKick or state.LateCancelPending or modules.Controls.IsOnCooldown("Kick")or modules.ClientShoot.IsCharging()
            or modules.Pass.IsCharging()or modules.Controls.IsOnCooldown("Kick")or state.MagnetStealInput
            or modules.Tackle.IsSlideTackling()or modules.Dive.IsDiveConstraintActive(root)
            or modules.Volley.IsAvailable(player.Character)then return false end
        local enemy=kickTarget(root)
        if not enemy then return false end
        if modules.Renderer.GetOwnedUserId()==enemy.UserId
            and(config.AutoTackle or config.KeeperAutoTackle)and not modules.Controls.IsOnCooldown("Tackle")then return false end
        local input=modules.Controls.CreateInput("Kick")
        if not input then return false end
        state.AutoKickTarget=enemy.Root.Position
        state.AutoKickStarting=true state.AutoKickInput=input
        local direction=flat(state.AutoKickTarget-root.Position)
        if direction then modules.TurnControl.LockAutoRotate("AxisAutoKick",direction)end
        local ok,err=pcall(modules.ClientShoot.HandleInputBegan,input,false)
        state.AutoKickStarting=nil
        if ok and modules.ClientShoot.IsCharging()then
            activeKick={Enemy=enemy,Input=input,ReleaseAt=now+chargeConstants(player.Character).MaximumChargeSeconds}
            clearCatch()
            return true
        end
        if not ok then state.Errors["auto kick start"]=tostring(err)end
        clearKick(true)nextKick=now+.4
        return false
    end
    local function catchStep(root,now)
        local winding=modules.RainbowFlick.GetWindingUpUntil(player)
        if winding then state.CatchFlickPauseUntil=now+1.5 end
        if state.FlickTechActive or state.FlickPending or now<(state.CatchFlickPauseUntil or 0)then
            clearCatch()return
        end
        if not config.CatchBall or(context.IsGoalkeeper()and config.AutoGoalkeeper)or context.OwnsBall()or modules.Renderer.GetOwnedUserId()
            or modules.ClientShoot.IsCharging()or modules.Pass.IsCharging()
            or modules.Tackle.IsSlideTackling()or modules.Dive.IsDiveConstraintActive(root)then
            clearCatch()return
        end
        local humanoid=player.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid then clearCatch()return end
        local manual=state.ReadManualMove and state.ReadManualMove(player.Character)
        if typeof(manual)=="Vector3"and manual.Magnitude>.1 then
            clearCatch()nextCatch=now+.2 return
        end
        if catchTarget and now<catchUntil then
            local direction=flat(catchTarget-root.Position)
            if direction then
                state.CatchDirection=direction state.CatchTarget=catchTarget
                local speed=math.clamp(config.CatchBoostSpeed,20,65)
                local velocity=root.AssemblyLinearVelocity
                local remaining=Vector3.new(catchTarget.X-root.Position.X,0,catchTarget.Z-root.Position.Z).Magnitude
                if remaining<=2 then clearCatch()return end
                speed=math.min(speed,remaining/.16)
                root.AssemblyLinearVelocity=Vector3.new(direction.X*speed,velocity.Y,direction.Z*speed)
            end
            return
        end
        clearCatch()
        if now<nextCatch or now<nextPredict then return end
        nextPredict=now+.12
        local ball,boundary=modules.Renderer.GetAuthoritativeMovementState()
        if not ball or not boundary then return end
        local serverNow=modules.Clock.GetSmoothedServerTime()
        local current=modules.Physics.GetStateAtTime(ball,serverNow,boundary)
        if not current or not finite(current.Position)or current.Mode=="Resting"then return end
        local range=math.clamp(config.CatchBallRange,8,40)
        if(current.Position-root.Position).Magnitude>range*2+10 then return end
        local landing=modules.Physics.GetLanding(current,boundary,serverNow,2.5)
        if not landing or not finite(landing.Position)then return end
        local delta=landing.Position-root.Position
        if Vector3.new(delta.X,0,delta.Z).Magnitude>range or current.Position.Y<root.Position.Y+3 then return end
        local flight=ball.FlightStartedAt or ball.StartedAt
        if flight and lastFlight==flight then return end
        local speed=math.clamp(config.CatchBoostSpeed,20,65)
        local grounded=modules.CharacterControllers.IsLanded(player.Character,humanoid)
        local gravity=workspace.Gravity
        local jumpHeight=math.clamp(config.CatchJumpHeight,6,24)
        local destination,contactTime,height
        for i=2,10 do
            local t=i*.1
            local sample=modules.Physics.GetStateAtTime(current,serverNow+t,boundary)
            if sample and finite(sample.Position)then
                local offset=sample.Position-root.Position
                local horizontal=Vector3.new(offset.X,0,offset.Z).Magnitude
                local upward=(offset.Y-2.5+gravity*t*t*.5)/t
                local needed=upward>0 and upward*upward/(2*gravity)or 0
                if horizontal<=range and field_rules.Reachable(horizontal,speed,t,state.Latency and state.Latency.OneWay or state.DribblePing or 0,2)and needed<=jumpHeight
                    and sample.Position.Y>=root.Position.Y+1 then
                    destination=sample.Position contactTime=t height=math.max(6,needed)break
                end
            end
        end
        if not destination then
            local seconds=landing.Time-serverNow
            local groundDistance=Vector3.new(delta.X,0,delta.Z).Magnitude
            if seconds>.15 and field_rules.Reachable(groundDistance,speed,seconds,state.Latency and state.Latency.OneWay or state.DribblePing or 0,2)then
                destination=landing.Position contactTime=math.min(seconds,.8)
            else return end
        end
        if height and grounded then
            local oldHeight=humanoid.JumpHeight
            local jumped=modules.CharacterControllers.RequestJump(player.Character,humanoid,height)
            if humanoid.Parent and humanoid.JumpHeight~=oldHeight then humanoid.JumpHeight=oldHeight end
            if not jumped then return end
        elseif height and not grounded then return end
        lastFlight=flight
        catchTarget=destination catchUntil=now+math.min(contactTime+.08,.8)
        nextCatch=now+1.1
        state.CatchTarget=destination
        state.CatchDirection=flat(destination-root.Position)
    end
    function extension.Step(root,hasBall)
        if not context.CanAct()then clearKick(true)clearCatch()return false end
        local now=os.clock()
        if kickStep(root,hasBall,now)then return true end
        catchStep(root,now)
        return false
    end
    function extension.Cleanup()extension.Reset()end
    return extension
end
]==],
    Appearance=[==[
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
]==],
    Identity=[=[
return function(context)
    local config=context.Config
    local player=context.Player
    local gui=player:WaitForChild("PlayerGui")
    local streakSettings=context.Modules.WinStreakSettings
    local playerSettings=context.Modules.PlayerSettings
    local nametagTemplate=context.Modules.NametagTemplate
    local ownTagSetting=playerSettings.Names.ShowOwnNametag
    local records={Name=setmetatable({},{__mode="k"}),Level=setmetatable({},{__mode="k"}),Streak=setmetatable({},{__mode="k"})}
    local levelLabels=setmetatable({},{__mode="k"})
    local fallbackTag
    local originalStreak,appliedStreak,streakCaptured
    local originalTagSetting,forcedTag
    local nextNameScan=0
    local controller={}
    local function child(root,...)
        for index=1,select("#",...)do
            root=root and root:FindFirstChild(select(index,...))
        end
        return root
    end
    local function put(group,object,property,value)
        if not object or not object.Parent then return end
        local properties=group[object]
        if not properties then properties={}group[object]=properties end
        local current=object[property]
        local record=properties[property]
        if not record then record={Original=current}properties[property]=record
        elseif current~=record.Last then record.Original=current end
        if current~=value then object[property]=value end
        record.Last=value
    end
    local function restore(group)
        for object,properties in pairs(group)do
            if object.Parent then
                for property,record in pairs(properties)do
                    if object[property]==record.Last then object[property]=record.Original end
                end
            end
            group[object]=nil
        end
    end
    local function clearLevelLabels()
        for label in pairs(levelLabels)do
            if label.Parent then label:Destroy()end
            levelLabels[label]=nil
        end
        if fallbackTag then fallbackTag:Destroy()fallbackTag=nil end
    end
    local function syncOwnTag(active)
        if active and not forcedTag then
            originalTagSetting=playerSettings.GetLocal(ownTagSetting)
            if originalTagSetting~=true then
                playerSettings.SetLocal(ownTagSetting,true)
                forcedTag=true
            end
        elseif not active and forcedTag then
            if playerSettings.GetLocal(ownTagSetting)==true then
                playerSettings.SetLocal(ownTagSetting,originalTagSetting)
            end
            originalTagSetting=nil forcedTag=nil
        end
    end
    local function ownProfile(content,name)
        local card=child(content,"Left","Card")
        local handle=card and card:FindFirstChild("Handle",true)
        return handle and(handle.Text=="@"..player.Name or handle.Text=="@"..name)
    end
    local function ownNameSurface(object,name)
        local tags=gui:FindFirstChild("Nametags")
        local character=player.Character
        local node=object
        for _=1,7 do
            if not node then break end
            if node:IsA("BillboardGui")and node.Parent==tags then
                local adornee=node.Adornee
                return adornee and character and(adornee==character or adornee:IsDescendantOf(character))
            end
            local user=node:FindFirstChild("User")
            local score=node:FindFirstChild("Score")
            local username=user and user:FindFirstChild("Username")
            if score and username then
                return username.Text=="@"..player.Name or username.Text=="@"..name
            end
            local title=node:FindFirstChild("Title")
            username=node:FindFirstChild("Username")
            if title and username then
                return username.Text=="@"..player.Name or username.Text=="@"..name
                    or username.Text==player.Name or username.Text==name
            end
            node=node.Parent
        end
        return true
    end
    local function nameStep(name)
        local display=player.DisplayName
        local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        local characterName=humanoid and humanoid.DisplayName or display
        local function convert(value)
            if value==display or value==characterName or value==player.Name then return name end
            if value=="@"..player.Name then return "@"..name end
            if display~=""and value:sub(1,#display)==display and value:find("Profile",#display+1,true)then
                return name..value:sub(#display+1)
            end
            return nil
        end
        local targets={}
        local function add(object)
            if object and(object:IsA("TextLabel")or object:IsA("TextButton"))then targets[#targets+1]=object end
        end
        local function scan(root)
            if not root then return end
            for _,object in ipairs(root:GetDescendants())do add(object)end
        end
        local tags=gui:FindFirstChild("Nametags")
        if tags then
            for _,billboard in ipairs(tags:GetChildren())do
                if billboard:IsA("BillboardGui")then add(child(billboard,"Scale","DisplayName"))end
            end
        end
        local profile=child(gui:FindFirstChild("Profile"),"YYCenter","Offset","Profile","Content")
        if profile then
            add(profile:FindFirstChild("Title"))
            local card=child(profile,"Left","Card")
            if card then add(card:FindFirstChild("DisplayName",true))add(card:FindFirstChild("Handle",true))end
        end
        for _,screen in ipairs(gui:GetChildren())do
            if screen.Name:sub(1,11)=="Leaderboard"and screen.Enabled then
                local frame=screen:FindFirstChild("Frame")
                local function row(object)
                    add(child(object,"User","DisplayName"))
                    add(child(object,"User","Username"))
                end
                row(frame and frame:FindFirstChild("You"))
                local scale=child(frame,"List","ScrollingFrame","Scale")
                if scale then for _,object in ipairs(scale:GetChildren())do row(object)end end
            elseif(screen.Name=="Scoreboard"or screen.Name=="MatchResults")and screen.Enabled then
                scan(screen)
            end
        end
        for _,object in ipairs(targets)do
            if object:IsA("TextLabel")or object:IsA("TextButton")then
                local properties=records.Name[object]
                local record=properties and properties.Text
                local current=object.Text
                local source=record and current==record.Last and record.Original or current
                local replacement=ownNameSurface(object,name)and convert(source)or nil
                if replacement then
                    put(records.Name,object,"Text",replacement)
                elseif record then
                    records.Name[object]=nil
                end
            end
        end
    end
    local function ownNametag(billboard,character)
        local adornee=billboard.Adornee
        return adornee and character and(adornee==character or adornee:IsDescendantOf(character))
    end
    local function levelStep(level,name)
        local text="Level "..level
        local hud=child(gui:FindFirstChild("Stats"),"YYRight","Offset","Level","Stats","Level")
        if hud then
            put(records.Level,hud,"Text",text)
            local panel=hud.Parent and hud.Parent.Parent
            if panel then put(records.Level,panel,"Visible",true)end
        end
        local profile=child(gui:FindFirstChild("Profile"),"YYCenter","Offset","Profile","Content")
        if profile and ownProfile(profile,name)then
            local career=child(profile,"Right","ScrollingFrame","Scale","CareerFacts","Level")
            if career then put(records.Level,career,"Text",'Level <font transparency="0"><b>'..level..'</b></font>')end
        end
        local nametags=gui:FindFirstChild("Nametags")
        local character=player.Character
        local found=false
        if nametags and character then
            for _,billboard in ipairs(nametags:GetChildren())do
                if billboard:IsA("BillboardGui")and ownNametag(billboard,character)then
                    found=true
                    local scale=billboard:FindFirstChild("Scale")
                    local display=scale and scale:FindFirstChild("DisplayName")
                    if display then
                        local label=scale:FindFirstChild("AxisLevel")
                        if not label then
                            label=display:Clone()
                            label.Name="AxisLevel"
                            label.AnchorPoint=Vector2.new(.5,0)
                            label.Position=UDim2.fromScale(.5,.76)
                            label.Size=UDim2.fromScale(.9,.2)
                            label.BackgroundTransparency=1
                            label.TextScaled=true
                            label.Parent=scale
                            levelLabels[label]=true
                        end
                        label.Text=text
                    end
                end
            end
        end
        if found then
            if fallbackTag then fallbackTag:Destroy()fallbackTag=nil end
        elseif character and nametagTemplate then
            local root=character:FindFirstChild("HumanoidRootPart")
            if root then
                if not fallbackTag or not fallbackTag.Parent then
                    fallbackTag=nametagTemplate:Clone()
                    fallbackTag.Name="AxisLevelNametag"
                    local scale=fallbackTag:FindFirstChild("Scale")
                    local display=scale and scale:FindFirstChild("DisplayName")
                    if scale and display then
                        for _,object in ipairs(scale:GetChildren())do
                            if object~=display and object:IsA("GuiObject")then object.Visible=false end
                        end
                    end
                    fallbackTag.Parent=gui
                end
                fallbackTag.Adornee=root
                local display=child(fallbackTag,"Scale","DisplayName")
                if display then display.Text=text end
            end
        end
    end
    local function applyFlame(flame,value)
        if not flame then return end
        local number=flame:FindFirstChild("Number")
        local stroke=number and number:FindFirstChildOfClass("UIStroke")
        if not number or not stroke then return end
        local tier=streakSettings.GetFlameTier(value)
        put(records.Streak,flame,"Image",tier.Image)
        put(records.Streak,number,"Text",tostring(value))
        put(records.Streak,stroke,"Color",tier.CoreColor)
        put(records.Streak,flame,"Visible",value>=streakSettings.ShownFrom)
    end
    local function streakStep(value,name)
        local attribute=streakSettings.Ranked.AttributeName
        local current=player:GetAttribute(attribute)
        if not streakCaptured then
            originalStreak=current
            streakCaptured=true
        elseif current~=appliedStreak then
            originalStreak=current
        end
        if current~=value then player:SetAttribute(attribute,value)end
        appliedStreak=value
        local profile=child(gui:FindFirstChild("Profile"),"YYCenter","Offset","Profile","Content")
        if profile and ownProfile(profile,name)then
            local row=child(profile,"Right","ScrollingFrame","Scale","RankedHead","Row","Streak")
            if row then
                put(records.Streak,row,"Visible",value>=streakSettings.ShownFrom)
                for _,item in ipairs({"CurrentLabel","Current","Rule"})do
                    local object=row:FindFirstChild(item)
                    if object then put(records.Streak,object,"Visible",value>=streakSettings.ShownFrom)end
                end
                applyFlame(child(row,"Current","Flame"),value)
                applyFlame(child(row,"Best","Flame"),value)
            end
        end
        local progress=child(gui:FindFirstChild("RankedProgress"),"YYCenter","Offset","Card","Rank","Flame")
        if progress then applyFlame(progress,value)end
    end
    local function leaderboardStep(name,level,streak)
        for _,screen in ipairs(gui:GetChildren())do
            if screen.Name:sub(1,11)=="Leaderboard"and screen.Enabled then
                local frame=screen:FindFirstChild("Frame")
                local rows={}
                local you=frame and frame:FindFirstChild("You")
                if you then rows[1]=you end
                local scale=child(frame,"List","ScrollingFrame","Scale")
                if scale then
                    for _,row in ipairs(scale:GetChildren())do
                        if row:FindFirstChild("User")and row:FindFirstChild("Score")then rows[#rows+1]=row end
                    end
                end
                for _,row in ipairs(rows)do
                    local username=child(row,"User","Username")
                    if row==you or username and(username.Text=="@"..player.Name or username.Text=="@"..name)then
                        if level then
                            local label=child(row,"Score","Level")
                            if label and label.Text:sub(1,6)=="Level "then
                                put(records.Level,label,"Text","Level "..level)
                            end
                        end
                        if streak and screen.Name=="LeaderboardStreak"then
                            local amount=child(row,"Score","Amount")
                            if amount then put(records.Streak,amount,"Text",tostring(streak))end
                        end
                    end
                end
            end
        end
    end
    function controller.Step()
        local name=tostring(config.SpoofName or ""):gsub("[<>%c]",""):sub(1,32)
        local level=config.LevelSpoofer and math.clamp(math.floor(tonumber(config.SpoofLevel)or 1),1,9999)or nil
        local streak=config.WinStreakSpoofer and math.clamp(math.floor(tonumber(config.SpoofWinStreak)or 0),0,9999)or nil
        syncOwnTag(config.NameSpoofer and name~=""or level~=nil or streak~=nil)
        if config.NameSpoofer and name~=""and os.clock()>=nextNameScan then
            nameStep(name)
            nextNameScan=os.clock()+.5
        end
        if level then levelStep(level,name)end
        if streak then streakStep(streak,name)end
        if level or streak then leaderboardStep(name,level,streak)end
    end
    function controller.ConfigChanged(key)
        if key=="NameSpoofer"or key=="SpoofName"then nextNameScan=0 end
        if(key=="NameSpoofer"or key=="SpoofName")and(not config.NameSpoofer or config.SpoofName=="")then
            restore(records.Name)
        end
        if key=="LevelSpoofer"and not config.LevelSpoofer then
            restore(records.Level)
            clearLevelLabels()
        end
        if key=="WinStreakSpoofer"and not config.WinStreakSpoofer then
            restore(records.Streak)
            if streakCaptured and player:GetAttribute(streakSettings.Ranked.AttributeName)==appliedStreak then
                player:SetAttribute(streakSettings.Ranked.AttributeName,originalStreak)
            end
            originalStreak=nil appliedStreak=nil streakCaptured=nil
        end
        if key=="NameSpoofer"or key=="SpoofName"or key=="LevelSpoofer"or key=="SpoofLevel"
            or key=="WinStreakSpoofer"or key=="SpoofWinStreak"then controller.Step()end
    end
    function controller.Cleanup()
        restore(records.Name)
        restore(records.Level)
        restore(records.Streak)
        clearLevelLabels()
        if streakCaptured and player:GetAttribute(streakSettings.Ranked.AttributeName)==appliedStreak then
            player:SetAttribute(streakSettings.Ranked.AttributeName,originalStreak)
        end
        syncOwnTag(false)
    end
    return controller
end
]=],
    UI=[=[
return function(context)
    local config=context.Config
    local state=context.State
    local uiSource=game:HttpGet("https://raw.githubusercontent.com/lofaif1234/axisui/main/source/library.lua")
    uiSource=assert(loadstring(context.FastUI))()(uiSource)
    local library=assert(loadstring(uiSource))()
    local field_rules=assert(loadstring(context.FieldRules))()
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
    library.Folders.Configs=library.Folders.Configs.."/private"
    if not isfolder(library.Folders.Configs)then makefolder(library.Folders.Configs)end
    local window=library:Window({Name="",SubName="",Logo=getcustomasset(logo),Wordmark=true})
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
    runService:BindToRenderStep("AxisSoccerMouseUnlock",Enum.RenderPriority.Camera.Value+1,syncMouse)
    state.MouseUnlockCleanup=function()
        runService:UnbindFromRenderStep("AxisSoccerMouseUnlock")
        window.IsOpen=false
        syncMouse()
    end
    local controls={}
    local bindsReady=false
    local bound={ShotAimbot=true,AutoGoalkeeper=true,BallMagnet=true,SpeedBoost=true,ItemAimbot=true,
        SpinShot=true,AutoKick=true,CatchBall=true,LateShotCancel=true,AutoPlay=true,AutoFlick=true,AutoBicycle=true,AutoTackle=true,TackleSpeed=true,IgnoreCorrections=true,HazardShield=true}
    local function toggle(section,key,name,color)
        local control=section:Toggle({Name=name,Flag="IS_"..key,Default=config[key],Callback=function(value)context.Set(key,value)end})
        controls[key]=control
        if bound[key]then control:GetBind({Flag="IS_"..key.."Key",Default=Enum.KeyCode.Backspace,Mode="Toggle",Callback=function(value)if bindsReady and not library.RestoringConfig then control:Set(value)end end})end
        if color then control:Colorpicker({Flag="IS_"..color,Default=config[color],Alpha=1,Callback=function(value)config[color]=value end})end
        return control
    end
    local function slider(section,key,name,minimum,maximum,step)
        local control=section:Slider({Name=name,Flag="IS_"..key,Default=config[key],Min=minimum,Max=maximum,Decimals=step or 1,Callback=function(value)context.Set(key,value)end})
        controls[key]=control
    end
    local function dropdown(section,key,name,items)
        local control=section:Dropdown({Name=name,Flag="IS_"..key,Default=config[key],Items=items,Callback=function(value)context.Set(key,value)end})
        controls[key]=control
    end
    local function textbox(section,key,name,numeric)
        local control=section:Textbox({Name=name,Flag="IS_"..key,Default=tostring(config[key]),Placeholder=name,Numeric=numeric,Finished=true,
            Callback=function(value)context.Set(key,value)end})
        controls[key]=control
    end
    local function multi(section,key,name,items)
        local control=section:Dropdown({Name=name,Flag="IS_"..key,Default=config[key],Items=items,Multi=true,
            Callback=function(value)context.Set(key,table.clone(value))end})
        controls[key]=control
    end
    local combat=window:Page({Name="Combat",Icon="134242818164054"})
    local shots=combat:Section({Name="Shooting",Side=1})
    toggle(shots,"ShotAimbot","Shot redirect")
    toggle(shots,"ShotRandomizer","Placement variety")
    dropdown(shots,"ShotPlacement","Placement",{"Auto","Upper Left","Upper Right","Lower Left","Lower Right","Center"})
    dropdown(shots,"TargetPost","Target goal",{"Automatic","Team1","Team2"})
    slider(shots,"ShootRange","Max distance",20,400,5)
    slider(shots,"SuperchargeRange","Supercharge max distance",20,400,5)
    slider(shots,"VolleyShotRange","Volley max distance",20,400,5)
    multi(shots,"ShotTypes","Shots",{"Ground","First-Time","Volleys"})
    toggle(shots,"ShotBoost","Power boost")
    slider(shots,"ShotBoostMultiplier","Boost multiplier",1,1.5,.05)
    slider(shots,"ShotMargin","Post clearance",1.5,4,.1)
    toggle(shots,"UnsavableShot","Unsavable shot")
    toggle(shots,"PerfectCharge","Perfect charge")
    toggle(shots,"FlickShot","Flick shot")
    toggle(shots,"CurveShot","Curve shot")
    dropdown(shots,"CurveSide","Curve side",{"Auto","Mine","Left","Right"})
    toggle(shots,"LateShotCancel","Late shot cancel")
    dropdown(shots,"LateCancelMode","Cancel mode",{"Legit","Blatant"})
    slider(shots,"LateCancelMargin","Cancel safety (ms)",10,100,5)
    toggle(shots,"FeintShot","Feint shot")
    slider(shots,"FeintChance","Feint chance (%)",0,100)
    dropdown(shots,"FeintMode","Feint mode",{"Legit","Blatant","Semi Legit","Wall Flick","Pass Feint"})
    toggle(shots,"FeintDelay","Feint delay")
    slider(shots,"FeintTime","Feint duration",.6,1.6,.05)
    toggle(shots,"ShotPreview","Shot preview","ShotColor")
    local cancelShot
    cancelShot=shots:Toggle({Name="Cancel shot",Flag="IS_CancelShot",Default=false,Callback=function(value)
        if value and bindsReady then
            context.CancelShot()
            task.defer(function()if cancelShot and cancelShot.Value then cancelShot:Set(false)end end)
        end
    end})
    local cancelBind=cancelShot:GetBind({Flag="IS_ShotCancelKey",Default=Enum.KeyCode.Backspace,Mode="Hold"})
    context.Connect(input.InputBegan,function(event)
        if not bindsReady or input:GetFocusedTextBox() or library.BindModal then return end
        local key=cancelBind:Get()
        if key~=tostring(Enum.KeyCode.Backspace)
            and (tostring(event.KeyCode)==key or tostring(event.UserInputType)==key) then
            cancelShot:Set(true)
        end
    end)
    local feintPool=combat:Section({Name="Feint randomiser",Side=1})
    toggle(feintPool,"FeintRandomizer","Randomise feint mode")
    toggle(feintPool,"FeintPoolLegit","Legit")
    toggle(feintPool,"FeintPoolBlatant","Blatant")
    toggle(feintPool,"FeintPoolSemiLegit","Semi Legit")
    toggle(feintPool,"FeintPoolWall","Wall Flick")
    toggle(feintPool,"FeintPoolPass","Pass Feint")
    local passing=combat:Section({Name="Passing",Side=2})
    toggle(passing,"AutoPass","Auto pass")
    slider(passing,"PassRange","Range",15,160)
    toggle(passing,"SafePass","Safe lanes")
    slider(passing,"PassClearance","Clearance",3,18)
    toggle(passing,"AutoVolley","Auto volley")
    slider(passing,"AutoVolleyRange","Volley range",20,110)
    toggle(passing,"KeeperClearAimbot","Keeper clear aim")
    toggle(passing,"AutoCallForPass","Call for pass")
    slider(passing,"CallInterval","Call interval",1,8,.1)
    local tricks=combat:Section({Name="Tricks",Side=2})
    toggle(tricks,"AutoBicycle","Auto bicycle kick")
    slider(tricks,"BicycleRange","Bicycle range",20,160,5)
    toggle(tricks,"AutoFlick","Auto flick")
    slider(tricks,"AutoFlickRange","Auto flick range",4,20,1)
    local defense=combat:Section({Name="Defense",Side=1})
    toggle(defense,"TackleAimbot","Tackle aim")
    toggle(defense,"TackleClosest","Target closest opponent")
    toggle(defense,"AutoTackle","Auto tackle")
    toggle(defense,"AutoKick","Auto kick")
    slider(defense,"AutoKickRange","Kick range",2,9,.5)
    dropdown(defense,"TackleMode","Tackle mode",{"Legit","Blatant"})
    slider(defense,"TackleRange","Tackle range",5,27)
    toggle(defense,"TackleSpeed","Tackle boost")
    slider(defense,"TackleSpeedMultiplier","Boost multiplier",1,1.5,.05)
    toggle(defense,"AutoDribble","Auto dribble")
    slider(defense,"DribbleRange","Dribble range",5,25)
    local keeper=combat:Section({Name="Goalkeeper",Side=2})
    toggle(keeper,"AutoGoalkeeper","Enabled")
    dropdown(keeper,"KeeperMode","Mode",{"Automatic","Silent"})
    toggle(keeper,"SilentDiveBoost","Silent dive boost")
    slider(keeper,"SilentDiveBoostMultiplier","Boost strength",1,2,.05)
    toggle(keeper,"KeeperAntiRedirect","Anti redirect")
    toggle(keeper,"AntiFlyingJump","Anti flying jump")
    toggle(keeper,"KeeperAutoPosition","Auto position")
    slider(keeper,"KeeperArcDepth","Position depth",2,10,.5)
    toggle(keeper,"KeeperAutoTackle","Auto tackle")
    slider(keeper,"KeeperTackleRange","Tackle range",4,24)
    slider(keeper,"KeeperReaction","Reaction lead",.05,.45,.01)
    slider(keeper,"KeeperContactLead","Tackle reaction lead",0,.45,.01)
    toggle(keeper,"KeeperDiveOnContact","Dive on contact")
    slider(keeper,"KeeperDiveRange","Dive range",5,18,.5)
    local items=combat:Section({Name="Items",Side=2})
    toggle(items,"ItemAimbot","Item aim")
    slider(items,"ItemAimFOV","Aim FOV",30,500)
    toggle(items,"ShowItemFOV","Show FOV","ItemFOVColor")
    toggle(items,"AutoUseItem","Auto use")
    local techPage=window:Page({Name="Tech",Icon="7733799969"})
    local spinSection=techPage:Section({Name="Spin shoot",Side=2})
    toggle(spinSection,"SpinShot","Spin shoot")
    dropdown(spinSection,"SpinShotTurn","Turn",{"90\194\176","180\194\176","360\194\176"})
    slider(spinSection,"SpinShotSpeed","Spin speed",.25,4,.05)
    local flickSection=techPage:Section({Name="Flick tech",Side=1})
    local flickToggle=toggle(flickSection,"FlickTech","Flick tech")
    local flickBind=flickToggle:GetBind({Flag="IS_FlickTechKey",Default=Enum.KeyCode.V,Mode="Hold",Callback=function()end})
    slider(flickSection,"FlickTechShotDelay","Jump to shot delay (ms)",0,500,10)
    context.Connect(input.InputBegan,function(event,processed)
        if processed or not bindsReady or library.RestoringConfig or library.BindModal
            or input:GetFocusedTextBox()or event.UserInputType==Enum.UserInputType.Touch then return end
        local key=flickBind:Get()
        if key~=tostring(Enum.KeyCode.Backspace)and(tostring(event.KeyCode)==key or tostring(event.UserInputType)==key)then
            context.TriggerFlickTech()
        end
    end)
    local visuals=window:Page({Name="Visuals",Icon="100033680381365"})
    local players=visuals:Section({Name="Players",Side=1})
    toggle(players,"PlayerESP","Boxes","EnemyColor")
    toggle(players,"PlayerNames","Names","NameColor")
    toggle(players,"PlayerHealth","Health","HealthColor")
    toggle(players,"PlayerDistance","Distance","DistanceColor")
    toggle(players,"PlayerSkeletons","Skeletons","SkeletonColor")
    slider(players,"SkeletonThickness","Thickness",1,4,.1)
    toggle(players,"PlayerTracers","Tracers","TracerColor")
    toggle(players,"ShowTeammates","Teammates","TeamColor")
    toggle(players,"TackleWarning","Tackle warning","WarningColor")
    slider(players,"ESPDistance","Max distance",50,2000)
    local chams=visuals:Section({Name="Chams",Side=2})
    toggle(chams,"PlayerChams","Enabled","ChamsColor")
    dropdown(chams,"ChamsMaterial","Material",{"SmoothPlastic","Plastic","Neon","ForceField","Glass","Metal","DiamondPlate","Foil","Wood","Marble","Ice","Fabric"})
    slider(chams,"ChamsTransparency","Transparency",0,.9,.05)
    toggle(chams,"PlayerGlow","Glow","GlowColor")
    toggle(chams,"PlayerShader","Shader chams","ShaderColor")
    local ball=visuals:Section({Name="Ball",Side=2})
    local function cosmeticNames(folder)
        local names={"Default"}
        local cosmetics=game:GetService("ReplicatedStorage"):FindFirstChild("Cosmetics")
        local catalog=cosmetics and cosmetics:FindFirstChild(folder)
        if catalog then
            for _,item in ipairs(catalog:GetChildren())do
                if item.Name~="Default" then names[#names+1]=item.Name end
            end
            table.sort(names,function(a,b)
                if a=="Default" then return b~="Default" end
                if b=="Default" then return false end
                return a<b
            end)
        end
        return names
    end
    toggle(ball,"BallESP","Ball ESP","BallColor")
    toggle(ball,"FlightPath","Flight path","PathColor")
    toggle(ball,"FlightPathText","Flight path text")
    slider(ball,"FlightPathSeconds","Prediction seconds",.5,5,.1)
    toggle(ball,"LandingMarker","Landing marker","LandingColor")
    toggle(ball,"BallChanger","Ball changer")
    dropdown(ball,"BallSkin","Ball skin",cosmeticNames("Balls"))
    local effects=visuals:Section({Name="Goal effect",Side=2})
    toggle(effects,"GoalEffectChanger","Goal effect changer")
    dropdown(effects,"GoalEffect","Goal effect",cosmeticNames("Goal Effects"))
    local jersey=visuals:Section({Name="Jersey",Side=2})
    toggle(jersey,"JerseyChanger","Jersey changer")
    dropdown(jersey,"JerseySkin","Jersey",cosmeticNames("Jerseys"))
    local identity=visuals:Section({Name="Identity",Side=2})
    toggle(identity,"NameSpoofer","Name spoofer")
    textbox(identity,"SpoofName","Name",false)
    toggle(identity,"WinStreakSpoofer","Win streak spoofer")
    textbox(identity,"SpoofWinStreak","Win streak",true)
    toggle(identity,"LevelSpoofer","Level spoofer")
    textbox(identity,"SpoofLevel","Level",true)
    local world=visuals:Section({Name="World items",Side=1})
    toggle(world,"ItemBoxESP","Item boxes","ItemBoxColor")
    toggle(world,"WorldItemESP","World items","ItemColor")
    toggle(world,"ProjectileESP","Projectiles","ProjectileColor")
    local utility=window:Page({Name="Utility",Icon="112148279212860"})
    if input.TouchEnabled then
        local touch=utility:Section({Name="Mobile buttons",Side=2})
        toggle(touch,"MobileActions","Show action buttons")
        slider(touch,"MobileActionScale","Button size",.65,1.5,.05)
        slider(touch,"MobileActionX","Horizontal position",0,1,.01)
        slider(touch,"MobileActionY","Vertical position",0,1,.01)
        toggle(touch,"MobileAimButton","Show button 1")toggle(touch,"MobileFlickButton","Show button 2")
        toggle(touch,"MobileKeeperButton","Show button 3")toggle(touch,"MobileMagnetButton","Show button 4")
        local choices={"None","Aim","Flick shot","Goalkeeper","Ball magnet","Auto dribble","Auto tackle","Auto kick","Catch the ball","Feint shot","Curve shot","Spin shoot","Flick tech","Auto pass","Auto sprint","Speed boost"}
        for i=1,4 do dropdown(touch,"MobileSlot"..i,"Button "..i.." action",choices)end
    end
    local connectionSettings=utility:Section({Name="Connection",Side=2})
    toggle(connectionSettings,"PingCompensation","Ping compensation")
    local movement=utility:Section({Name="Movement",Side=1})
    toggle(movement,"SpeedBoost","Speed boost")
    slider(movement,"SpeedMultiplier","Multiplier",1,2,.05)
    toggle(movement,"IgnoreCorrections","Ignore position corrections")
    toggle(movement,"AntiRagdoll","Anti ragdoll")
    toggle(movement,"AutoSprint","Auto sprint")
    toggle(movement,"InfiniteStamina","Infinite stamina")
    toggle(movement,"NoBallSlowdown","No ball slowdown")
    toggle(movement,"FullSpeedCharge","Full speed charge")
    local possession=utility:Section({Name="Possession",Side=2})
    toggle(possession,"BallMagnet","Ball magnet")
    slider(possession,"MagnetRange","Range",4,24)
    slider(possession,"MagnetStealRange","Steal distance",2,5,.1)
    slider(possession,"MagnetCooldown","Cooldown",.3,2,.1)
    toggle(possession,"CatchBall","Catch the ball")
    slider(possession,"CatchBallRange","Catch range",8,40,1)
    slider(possession,"CatchBoostSpeed","Catch boost speed",20,65,1)
    slider(possession,"CatchJumpHeight","Catch jump height",6,24,1)
    local appearanceSection=utility:Section({Name="Appearance",Side=1})
    toggle(appearanceSection,"CustomModel","Custom model")
    dropdown(appearanceSection,"ModelPreset","Preset",{"Baby Sponge","Triple T","Mega Skipper","Chunky Triple T","Mama Coco Suit","Mini Cristiano Ronaldo","Hulk","Terence Bird","Snow Leopard Mei Mei","Little Kitten"})
    local automation=utility:Section({Name="Automation",Side=2})
    toggle(automation,"AutoPlay","Auto play")
    local hazards=utility:Section({Name="Hazards",Side=1})
    toggle(hazards,"HazardShield","Hazard shield")
    dropdown(hazards,"HazardMode","Mode",{"Walk Over","Block"})
    toggle(hazards,"HazardESP","Hazard ESP","HazardColor")
    if context.BuildPrivate then context.BuildPrivate(library,window)end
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
    if game:GetService("UserInputService").TouchEnabled then
        local mobile=Instance.new("ScreenGui")
        mobile.Name="AxisSoccerMobile"
        mobile.ResetOnSpawn=false
        mobile.IgnoreGuiInset=false
        mobile.DisplayOrder=150
        mobile.Parent=playerGui
        state.MobileGui=mobile
        local dock=Instance.new("Frame")
        dock.AnchorPoint=Vector2.new(1,0)
        dock.Position=UDim2.new(1,-12,0,70)
        dock.Size=UDim2.fromOffset(260,42)
        dock.BackgroundColor3=library.Theme.Background
        dock.BorderSizePixel=0
        dock.Parent=mobile
        local layout=Instance.new("UIListLayout")
        layout.FillDirection=Enum.FillDirection.Horizontal
        layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
        layout.VerticalAlignment=Enum.VerticalAlignment.Center
        layout.Padding=UDim.new(0,4)
        layout.Parent=dock
        local buttons={}
        local assignments={Aim="ShotAimbot",["Flick shot"]="FlickShot",Goalkeeper="AutoGoalkeeper",["Ball magnet"]="BallMagnet",
            ["Auto dribble"]="AutoDribble",["Auto tackle"]="AutoTackle",["Auto kick"]="AutoKick",["Catch the ball"]="CatchBall",
            ["Feint shot"]="FeintShot",["Curve shot"]="CurveShot",["Spin shoot"]="SpinShot",["Flick tech"]="FlickTech",
            ["Auto pass"]="AutoPass",["Auto sprint"]="AutoSprint",["Speed boost"]="SpeedBoost"}
        for slot,entry in ipairs({{"ShotAimbot","Aim"},{"FlickShot","Flick"},{"AutoGoalkeeper","Keeper"},{"BallMagnet","Magnet"}})do
            local key,label=entry[1],entry[2]
            local button=Instance.new("TextButton")
            button.Name=key
            button.Size=UDim2.fromOffset(61,34)
            button.BackgroundColor3=library.Theme.Element
            button.BorderSizePixel=0
            button.TextColor3=library.Theme.Text
            button.TextSize=12
            button.Font=Enum.Font.GothamMedium
            button.Text=label
            button.Parent=dock
            buttons[key]={Button=button,Label=label,Slot=slot}
            context.Connect(button.Activated,function()
                local selected=assignments[config["MobileSlot"..slot]]
                local control=selected and controls[selected]
                if control then control:Set(not config[selected])end
            end)
        end
        local elapsed=0
        context.Connect(game:GetService("RunService").Heartbeat,function(dt)
            elapsed+=dt
            if elapsed<.2 then return end
            elapsed=0
            local enabled={ShotAimbot=config.MobileAimButton,FlickShot=config.MobileFlickButton,AutoGoalkeeper=config.MobileKeeperButton,BallMagnet=config.MobileMagnetButton}
            local count=0 for key,entry in pairs(buttons)do if enabled[key]and assignments[config["MobileSlot"..entry.Slot]]then count+=1 end end
            local viewport=workspace.CurrentCamera.ViewportSize
            local w,h,x,y,bw,bh=field_rules.Dock(viewport.X,viewport.Y,config.MobileActionScale,config.MobileActionX,config.MobileActionY,math.max(1,count))
            local mobile=context.Modules.Mobile
            if mobile and mobile.GetControlRects then
                local ok,rects=pcall(mobile.GetControlRects)
                if ok and type(rects)=="table"then
                    local function clear(px,py)
                        for _,rect in ipairs(rects)do
                            if rect.Min and rect.Max and px<rect.Max.X+8 and px+w>rect.Min.X-8
                                and py<rect.Max.Y+8 and py+h>rect.Min.Y-8 then return false end
                        end
                        return true
                    end
                    if not clear(x,y)then
                        local bestX,bestY,bestDistance
                        local maxX,maxY=math.max(0,viewport.X-w),math.max(0,viewport.Y-h)
                        for ix=0,4 do for iy=0,4 do
                            local px,py=math.floor(maxX*ix/4),math.floor(maxY*iy/4)
                            local distance=(px-x)^2+(py-y)^2
                            if clear(px,py)and(not bestDistance or distance<bestDistance)then
                                bestX,bestY,bestDistance=px,py,distance
                            end
                        end end
                        if bestX then x,y=bestX,bestY end
                    end
                end
            end
            dock.Visible=config.MobileActions and count>0 dock.AnchorPoint=Vector2.zero dock.Position=UDim2.fromOffset(x,y)dock.Size=UDim2.fromOffset(w,h)
            for key,entry in pairs(buttons)do
                local label=config["MobileSlot"..entry.Slot]
                local selected=assignments[label]
                entry.Button.Visible=enabled[key]==true and selected~=nil entry.Button.Size=UDim2.fromOffset(bw,bh)
                entry.Button.TextScaled=true
                entry.Button.BackgroundColor3=selected and config[selected]and library.Theme.Accent or library.Theme.Element
                entry.Button.Text=label or entry.Label
            end
        end)
    end
    window:Init()
    bindsReady=true
    if cancelShot.Value then cancelShot:Set(false)end
    library.MenuKeybind=tostring(Enum.KeyCode.RightShift)
    return {Library=library,Window=window,Controls=controls}
end
]=],
    Visuals=[=[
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
        return create("TextLabel",{BackgroundTransparency=1,BorderSizePixel=0,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Color3.new(1,1,1),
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
            or config.PlayerTracers or config.PlayerChams or config.PlayerGlow or config.PlayerShader or config.TackleWarning
        if any then for _,actor in ipairs(state.Actors)do
            local model=actor.Character
            if model.Parent and actor.Root.Parent and(not actor.Friendly or config.ShowTeammates)and(actor.Root.Position-origin).Magnitude<=config.ESPDistance then
                seen[model]=true
                local entry=entries[model]or makeEntry(model)
                entry.Box.Visible=false entry.Name.Visible=false entry.Distance.Visible=false entry.Tags.Visible=false entry.Tracer.Visible=false entry.Health.Visible=false
                entry.Warning.Enabled=config.TackleWarning and state.HadBall and actor.Threat
                    and not actor.Friendly and (actor.Root.Position-origin).Magnitude<25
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
                    if config.PlayerTracers then drawLine(entry.Tracer,Vector2.new(camera.ViewportSize.X*.5,camera.ViewportSize.Y-3),bottom,config.TracerColor,1.2)end
                end
                if config.PlayerSkeletons then for _,bone in ipairs(entry.Bones)do
                    local a,b=model:FindFirstChild(bone.A),model:FindFirstChild(bone.B)
                    if a and b then local pa,va=project(camera,a.Position)local pb,vb=project(camera,b.Position)
                        if va and vb then drawLine(bone.Line,pa,pb,config.SkeletonColor,config.SkeletonThickness)end
                    end
                end end
                if config.PlayerChams or config.PlayerGlow or config.PlayerShader then
                    entry.Chams:Update(camera,config.ChamsColor,config.ChamsMaterial,config.ChamsTransparency,true,
                        {Base=config.PlayerChams,Glow=config.PlayerGlow,GlowColor=config.GlowColor,GlowIntensity=.8,Shader=config.PlayerShader,ShaderColor=config.ShaderColor,ShaderIntensity=.6})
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
]=],
    Chams=[=[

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
]=]
}
local field_rules=assert(loadstring(Sources.FieldRules))()
local env = getgenv and getgenv() or _G
local previous_config = env.AxisIllegalSoccer and table.clone(env.AxisIllegalSoccer.Config)
if env.AxisIllegalSoccer then
    env.AxisIllegalSoccer.Unload()
end
assert(game.GameId == 10155360168, "Illegal Soccer: unsupported universe")
local players = game:GetService("Players")
local run_service = game:GetService("RunService")
local input_service = game:GetService("UserInputService")
local mobile_device = input_service.TouchEnabled and not input_service.KeyboardEnabled
local http_service = game:GetService("HttpService")
local collection_service = game:GetService("CollectionService")
local local_player = players.LocalPlayer
local storage = game:GetService("ReplicatedStorage")
local player_gui = local_player:WaitForChild("PlayerGui")
local gui_parent = player_gui
local library, window
local feintStyles,timing
local spinShot
local flickTech
local extensions
local appearance
local identity
local player_visuals
local ui_controls = {}

local state = {
    Alive = true,
    Connections = {},
    Hooks = {},
    Errors = {},
    Actors = {},
    DribbleThreats = {},
    DribbleProbe = {},
    Items = {},
    Next = {},
    Points = {},
    Bounces = {},
    Version = "1.0.0",
}
local config = {
    CustomModel=false,ModelPreset="Baby Sponge",
    PingCompensation=true,FeintRandomizer=false,FeintPoolLegit=true,FeintPoolBlatant=true,
    FeintPoolSemiLegit=true,FeintPoolWall=true,FeintPoolPass=true,
    SpinShot=false,SpinShotSpeed=1,SpinShotTurn="360\194\176",
    FlickTech=false,FlickTechShotDelay=150,
    AutoKick=false,AutoKickRange=6,CatchBall=false,CatchBallRange=22,CatchBoostSpeed=42,CatchJumpHeight=14,
    KeeperAntiRedirect=true,AntiFlyingJump=true,
    SpeedBoost=false,SpeedMultiplier=1.3,AntiRagdoll=false,MagnetCooldown=.7,ShotMargin=2.5,
    PlayerNames=false,PlayerHealth=false,PlayerDistance=false,PlayerSkeletons=false,SkeletonThickness=1.2,
    PlayerGlow=false,PlayerShader=false,ChamsMaterial="Neon",ChamsTransparency=.25,
    NameColor=Color3.new(1,1,1),HealthColor=Color3.fromRGB(90,255,130),DistanceColor=Color3.new(1,1,1),
    SkeletonColor=Color3.fromRGB(65,155,255),TracerColor=Color3.fromRGB(65,155,255),ChamsColor=Color3.fromRGB(65,155,255),
    GlowColor=Color3.fromRGB(65,155,255),ShaderColor=Color3.fromRGB(65,155,255),ShotColor=Color3.fromRGB(65,155,255),
    LandingColor=Color3.fromRGB(103,227,198),ProjectileColor=Color3.fromRGB(255,130,90),ItemBoxColor=Color3.fromRGB(190,156,255),ItemFOVColor=Color3.new(1,1,1),
    ShotAimbot = false, ShotPlacement = "Auto", ShotRandomizer = false, TargetPost = "Automatic", ShootRange = 400,
    SuperchargeRange = 400, VolleyShotRange = 400, ShotTypes = {"Ground"}, ShotBoost = false, ShotBoostMultiplier = 1.5,
    UnsavableShot = false, PerfectCharge = false, AutoPass = false, SafePass = false, PassClearance = 7,
    LateShotCancel=false, LateCancelMode="Legit",LateCancelMargin=30,
    CurveShot = false, CurveSide = "Auto", FeintShot = false, FeintChance = 50, FeintTime = 1, FeintDelay = true, FeintMode = "Legit", FlickShot = false, KeeperAutoTackle = false, KeeperTackleRange = 12,
    KeeperDiveOnContact = true, KeeperDiveRange = 10, KeeperAutoPosition = false, KeeperArcDepth = 6,
    AutoVolley = false, AutoVolleyRange = 80, TackleAimbot = false, AutoTackle = false,
    AutoBicycle = false, BicycleRange = 80, AutoFlick = false, AutoFlickRange = 10,
    TackleClosest = false, TackleMode = "Legit", TackleSpeed = false, TackleSpeedMultiplier = 1.5,
    MobileActions=true,MobileActionScale=1,MobileActionX=.98,MobileActionY=.12,
    MobileSlot1="Aim",MobileSlot2="Flick shot",MobileSlot3="Goalkeeper",MobileSlot4="Ball magnet",
    MobileAimButton=true,MobileFlickButton=true,MobileKeeperButton=true,MobileMagnetButton=true,
    AutoDribble = false, AutoGoalkeeper = false, KeeperMode="Automatic", SilentDiveBoost=false, SilentDiveBoostMultiplier=1.2, KeeperClearAimbot = false,
    AutoCallForPass = false, AutoSprint = false, InfiniteStamina = false,
    NoBallSlowdown = false, FullSpeedCharge = false, BallMagnet = false,
    AutoPlay = false, IgnoreCorrections = false, HazardShield = false, HazardMode = "Walk Over",
    HazardESP = false, HazardColor = Color3.fromRGB(255,85,85),
    BallChanger = false, BallSkin = "Default", GoalEffectChanger = false, GoalEffect = "Default",
    JerseyChanger = false, JerseySkin = "Default",
    NameSpoofer = false, SpoofName = "", WinStreakSpoofer = false, SpoofWinStreak = 25,
    LevelSpoofer = false, SpoofLevel = 100,
    TackleWarning = false, WarningColor = Color3.fromRGB(255,120,70),
    FlightPath = false, FlightPathText = true, FlightPathSeconds = 3, LandingMarker = false,
    ShotPreview = false, BallESP = false, PlayerESP = false,
    PlayerTracers = false, PlayerChams = false, ItemBoxESP = false,
    WorldItemESP = false, ProjectileESP = false, ESPDistance = 600,
    ShowTeammates = true, ItemAimbot = false, ItemAimFOV = 180,
    ShowItemFOV = false, AutoUseItem = false, TackleRange = 15,
    DribbleRange = 14, MagnetRange = 14, MagnetStealRange = 3.2, PassRange = 100,
    CallInterval = 2.5, KeeperReaction = 0.18, KeeperContactLead = 0.12,
    EnemyColor = Color3.fromRGB(250, 109, 129),
    TeamColor = Color3.fromRGB(103, 191, 255),
    BallColor = Color3.fromRGB(255, 218, 116),
    ItemColor = Color3.fromRGB(190, 156, 255),
    PathColor = Color3.fromRGB(103, 227, 198),
}
if previous_config then
    for key, value in previous_config do
        if typeof(value) == typeof(config[key]) then config[key] = value end
    end
end
local autosave_path="Axis/Config/"..tostring(game.GameId).."/autosave.json"
if isfile and readfile and isfile(autosave_path)then
    local ok,saved=pcall(function()return http_service:JSONDecode(readfile(autosave_path))end)
    if ok and type(saved)=="table"then
        for key,default in pairs(config)do
            local value=saved["IS_"..key]
            if typeof(value)==typeof(default)then
                config[key]=value
            elseif typeof(default)=="Color3"and type(value)=="table"and type(value.Color)=="string"then
                local valid,color=pcall(Color3.fromHex,value.Color)
                if valid then config[key]=color end
            end
        end
    end
end

config.CustomModel=false

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    state.Connections[#state.Connections + 1] = connection
    return connection
end

local function guarded(name, callback, ...)
    if setthreadidentity then setthreadidentity(8)end
    local result=table.pack(pcall(callback,...))
    if not result[1]then state.Errors[name]=tostring(result[2])return nil end
    return table.unpack(result,2,result.n)
end

local function module(path)
    local object = storage
    for name in path:gmatch("[^.]+") do
        object = assert(object:FindFirstChild(name), "Missing game module: " .. path)
    end
    return require(object)
end

local modules = {
    Renderer = module("Client.Gameplay.Ball.Renderer"),
    Physics = module("Modules.Ball.Physics"),
    Shoot = module("Modules.Actions.Shoot"),
    KickCore = module("Modules.Actions.KickCore"),
    KickPowerups = module("Modules.Actions.KickPowerups"),
    Throw = module("Modules.Actions.Throw"),
    Carry = module("Modules.Ball.Carry"),
    Receiving = module("Modules.Ball.Receiving"),
    ActorTeams = module("Client.Gameplay.ActorTeams"),
    Practice = module("Client.Gameplay.PracticeSession"),
    PracticeBoundary = module("Modules.Gameplay.PracticeBoundaryWorld"),
    Actors = module("Modules.Characters.Actors"),
    Jerseys = module("Modules.Characters.Jerseys"),
    WinStreakSettings = module("Modules.Progression.WinStreakSettings"),
    PlayerSettings = module("Modules.PlayerSettings"),
    NametagTemplate = storage.Client.Gameplay.Nametags:FindFirstChild("Nametag"),
    Controls = module("Modules.Gameplay.Controls"),
    Keybinds = module("Modules.Gameplay.Keybinds"),
    ShotAssist = module("Modules.Actions.ShotAimAssist"),
    CharacterMotion = module("Modules.Characters.CharacterMotion"),
    CharacterControllers = module("Modules.Characters.CharacterControllers"),
    CommandTime = module("Modules.Gameplay.CommandTime"),
    Clock = module("Client.Player.CharacterMotionSmoothing"),
    Reticle = module("Client.Interface.Reticle"),
    Protocol = module("Modules.Actions.ActionRemoteProtocol"),
    ClientShoot = module("Client.Gameplay.Actions.Shoot"),
    Pass = module("Client.Gameplay.Actions.Pass"),
    Volley = module("Client.Gameplay.Actions.VolleyOpportunity"),
    AssistedPass = module("Modules.Actions.AssistedPass"),
    Dodge = module("Client.Gameplay.Actions.Dodge"),
    DodgeAction = module("Modules.Actions.Dodge"),
    SlideTackle = module("Modules.Actions.SlideTackle"),
    Tackle = module("Client.Gameplay.Actions.SlideTackleInput"),
    AimFacing = module("Modules.Actions.AimFacing"),
    TurnControl = module("Client.Gameplay.Player.TurnControl"),
    Call = module("Client.Gameplay.Actions.CallForPass"),
    Sprint = module("Client.Gameplay.Player.Sprint"),
    Movement = module("Client.Gameplay.Player.Movement"),
    TurnControl = module("Client.Gameplay.Player.TurnControl"),
    ActionMovement = module("Modules.Actions.ActionMovement"),
    Keeper = module("Client.Gameplay.Player.GoalkeeperRole"),
    Dive = module("Modules.Actions.GoalkeeperDive"),
    ActionCharge = module("Modules.Actions.ActionChargeState"),
    TackleEffects = module("Client.Gameplay.Actions.TackleEffects"),
    Hitboxes = module("Modules.Gameplay.HitboxSettings"),
    Mobile = module("Client.Interface.Mobile"),
    DiveAssist = module("Modules.Actions.GoalkeeperDiveAssist"),
    ChargePreview = module("Client.Gameplay.Actions.ChargePathPreview"),
    ItemUse = module("Client.Gameplay.ItemUseState"),
    Ragdoll = module("Modules.Characters.Ragdoll"),
    RainbowFlick = module("Modules.Actions.RainbowFlick"),
    BicycleKick = module("Modules.Actions.BicycleKick"),
    Remotes = module("Modules.Remotes"),
    GoalEffects = module("Client.Gameplay.Visual.GoalEffect"),
}
local fieldTracking=assert(loadstring(Sources.FieldTracking))()(modules)
local tackle_constants=modules.SlideTackle.Constants
local original_tackle_distance=tackle_constants.Distance
local original_tackle_dash=tackle_constants.StartupDashDistance
local disabled_corrections={}
local function set_correction_block(enabled)
    if enabled then
        local remote=modules.Remotes.Get("Characters","MovementCorrection")
        for _,connection in ipairs(getconnections(remote.OnClientEvent))do
            if not disabled_corrections[connection] then
                connection:Disable()
                disabled_corrections[connection]=true
            end
        end
    else
        for connection in pairs(disabled_corrections)do
            pcall(function()connection:Enable()end)
            disabled_corrections[connection]=nil
        end
    end
end

local function patch(target, key, factory)
    local original = assert(target[key], "Missing function: " .. key)
    local replacement = factory(original)
    target[key] = replacement
    state.Hooks[#state.Hooks + 1] = {target, key, original, replacement}
    return original
end

local function is_goalkeeper()
    local character=local_player.Character
    return character~=nil and character:GetAttribute("ActiveGoalkeeper")==true
end

local function root_of(character)
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function local_root()
    return root_of(local_player.Character)
end

local function flat(vector)
    local result = Vector3.new(vector.X, 0, vector.Z)
    return result.Magnitude > 0.001 and result.Unit or nil
end

local function ready(name, seconds)
    local now = os.clock()
    if now < (state.Next[name] or 0) then
        return false
    end
    state.Next[name] = now + seconds
    return true
end

local function owns_ball()
    return modules.Renderer.IsBoundBallOwnedBy(local_player.UserId)
end

local function can_act()
    local character = local_player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return humanoid and humanoid.Health > 0 and local_root()
        and(modules.ActorTeams.GetActorTeamName(local_player)~=nil or (modules.Practice.IsActive()or modules.Practice.IsInWing())or modules.Practice.IsInWing())
        and (config.AntiRagdoll or not character:GetAttribute("Ragdolled"))
        and not character:GetAttribute("Stunned")
        and not input_service:GetFocusedTextBox()
        and not(window and window.IsOpen)
end

local function refresh_actors()
    local list = {}
    local team = modules.ActorTeams.GetActorTeamName(local_player)
    local owner=modules.Renderer.GetOwnedUserId()
    for _, character in modules.Actors.GetAllCharacterModels() do
        local root = root_of(character)
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if character ~= local_player.Character and root and humanoid and humanoid.Health > 0 then
            local actor = modules.Actors.GetFromCharacter(character)
            local actor_team = modules.ActorTeams.GetCharacterTeamName(character)
            if (modules.Practice.IsActive()or modules.Practice.IsInWing()) then actor_team = actor_team or character:GetAttribute("PracticeTeam") end
            if actor then
                local friendly = team ~= nil and team == actor_team
                if (modules.Practice.IsActive()or modules.Practice.IsInWing()) and character:GetAttribute("PracticeTeam") then
                    if character:GetAttribute("ActiveGoalkeeper") or is_goalkeeper() then friendly = false end
                end
                local name = actor.DisplayName
                if not name or name == "" then name = character.Name == "PracticeBot" and "Practice Bot" or character.Name end
                local charging=modules.ActionCharge.IsCharging({Character=character})
                local sliding=modules.SlideTackle.GetSlidingUntil(character)~=nil
                local tags={}
                if owner==modules.Actors.GetUserId(actor) then tags[#tags+1]="BALL" end
                if charging then tags[#tags+1]="KICK" end
                if sliding then tags[#tags+1]="SLIDE" end
                if character:GetAttribute("Ragdolled") then tags[#tags+1]="DOWN" end
                if character:GetAttribute("ActiveGoalkeeper")==true then tags[#tags+1]="GK" end
                list[#list + 1] = {
                    Character = character, Root = root, Actor = actor,
                    UserId = modules.Actors.GetUserId(actor), Team = actor_team,
                    Friendly = friendly,
                    Name = name,
                    Keeper = character:GetAttribute("ActiveGoalkeeper") == true,
                    Tags=tags,Threat=charging or sliding,
                }
            end
        end
    end
    state.Actors = list
end

local function goal_for(own)
    if (modules.Practice.IsActive()or modules.Practice.IsInWing()) then
        if own then return modules.Practice.GetDefendedGoalPart(), "Practice" end
        local root = local_root()
        local best, distance = nil, math.huge
        local goalParts=modules.Practice.GetGoalParts()
        if not goalParts then
            goalParts={}
            local lobby=workspace:FindFirstChild("Lobby")
            local practice=lobby and lobby:FindFirstChild("Practice")
            local folder=practice and practice:FindFirstChild("Goals")
            if folder then for _,side in ipairs(folder:GetChildren())do
                local part=side:FindFirstChild("Goal")if part and part:IsA("BasePart")then goalParts[#goalParts+1]=part end
            end end
        end
        if config.TargetPost~="Automatic"then
            local offense={}
            for _,part in ipairs(goalParts)do if part.Parent.Name~="Defence"then offense[#offense+1]=part end end
            table.sort(offense,function(a,b)return a.Position.Z<b.Position.Z end)
            return offense[config.TargetPost=="Team1"and 1 or 2],"Practice"
        end
        for _, goal in goalParts do
            if root and goal.Parent.Name ~= "Defence" and (goal.Position - root.Position).Magnitude < distance then
                best, distance = goal, (goal.Position - root.Position).Magnitude
            end
        end
        return best, "Practice"
    end
    local map = workspace:FindFirstChild("Map")
    local data = map and map:FindFirstChild("Data")
    if not data then return nil end
    local team = modules.ActorTeams.GetActorTeamName(local_player)
    local name
    if not own and config.TargetPost ~= "Automatic" then
        name = config.TargetPost
    elseif team == "Team1" or team == "Team2" then
        name = own and team or (team == "Team1" and "Team2" or "Team1")
    end
    local side = name and data:FindFirstChild(name)
    return side and side:FindFirstChild("Goal"), name
end

local function get_mouth(goal)
    if (modules.Practice.IsActive()or modules.Practice.IsInWing()) then
        local axis = goal.Size.X >= goal.Size.Z and goal.CFrame.LookVector or goal.CFrame.RightVector
        local root = local_root()
        if root and axis:Dot(root.Position - goal.Position) < 0 then axis = -axis end
        return modules.ShotAssist.GetGoalMouth(goal, goal.Position + axis * 100)
    end
    local map = workspace:FindFirstChild("Map")
    local data = map and map:FindFirstChild("Data")
    local center = data and data:FindFirstChild("Center")
    return modules.ShotAssist.GetGoalMouth(goal, center and center.Position or Vector3.zero)
end

local function shot_clearance()
    return math.max(modules.Physics.BallRadius + .8, config.ShotMargin)
end

local function shot_mode()
    local character=local_player.Character
    if state.FlickVolley or state.VolleyTarget or character and not owns_ball()
        and modules.Volley.IsAvailable(character) then return "Volleys" end
    if state.ShotStartedWithBall==false then return "First-Time" end
    return "Ground"
end

local function shot_redirect_enabled()
    return config.ShotAimbot and table.find(config.ShotTypes,shot_mode())~=nil
end

local function within_shoot_range(goal)
    goal=goal or goal_for(false)
    local root=local_root()
    if not goal or not root then return false end
    local range=shot_mode()=="Volleys" and config.VolleyShotRange or config.ShootRange
    if modules.KickPowerups.GetMultiplier(local_player.Character)>1 then
        range=config.SuperchargeRange
    end
    if range>=400 then return true end
    local offset=goal.Position-root.Position
    return Vector3.new(offset.X,0,offset.Z).Magnitude<=range
end

local function shot_boost_active()
    return config.ShotBoost and not is_goalkeeper()
        and (state.ShotInput~=nil or state.AutoShot or shot_redirect_enabled())
end

local function safe_shot_target(target, mouth)
    if not mouth then return target end
    local clearance = math.min(shot_clearance(),math.max(0,mouth.HalfWidth-.25),math.max(0,(mouth.TopY-mouth.BottomY)*.5-.25))
    local width = math.max(0, mouth.HalfWidth - clearance - .5)
    local low = mouth.BottomY + clearance
    local high = math.max(low, mouth.TopY - clearance - math.min(1.5,(mouth.TopY-mouth.BottomY)*.15))
    local lateral = math.clamp((target - mouth.PlanePosition):Dot(mouth.Lateral), -width, width)
    local point = mouth.PlanePosition + mouth.Lateral * lateral
    return Vector3.new(point.X, math.clamp(target.Y, low, high), point.Z)
end

local function select_shot()
    local goal,team=goal_for(false)
    local root=local_root()
    if not goal or not root or not within_shoot_range(goal) then return nil end
    local mouth=get_mouth(goal)
    if not mouth then return nil end
    local clearance=math.min(shot_clearance(),math.max(0,mouth.HalfWidth-.25),math.max(0,(mouth.TopY-mouth.BottomY)*.5-.25))
    local width=math.max(0,mouth.HalfWidth-clearance)
    local low=mouth.BottomY+clearance
    local high=math.max(low,mouth.TopY-clearance)
    local middle=(low+high)*.5
    local function point(x,y)
        local position=mouth.PlanePosition+mouth.Lateral*x
        return safe_shot_target(Vector3.new(position.X,y,position.Z),mouth)
    end
    local placements={
        ["Upper Left"]=point(-width,high),["Upper Right"]=point(width,high),
        ["Lower Left"]=point(-width,low),["Lower Right"]=point(width,low),Center=point(0,middle),
    }
    if config.ShotPlacement~="Auto"then return placements[config.ShotPlacement]or placements.Center,goal end
    local keeper,nearest
    for _,actor in ipairs(state.Actors)do
        if actor.Keeper and(actor.Team==team or team=="Practice")and actor.Root.Parent then
            local distance=(actor.Root.Position-goal.Position).Magnitude
            if not nearest or distance<nearest then keeper=actor nearest=distance end
        end
    end
    local origin=root.Position
    local character=local_player.Character
    local tuning=modules.Physics.GetCharacterTuning(character)
    local damping=math.max(tuning.AirDamping or 0,0)
    local gravity=math.abs(tuning.Gravity.Y)
    local horizontalMultiplier=modules.KickPowerups.GetVelocityMultipliers(modules.KickPowerups.GetMultiplier(character))
    local boost=shot_boost_active() and config.ShotBoostMultiplier or 1
    local speed=modules.Shoot.Constants.Shot.MaximumSpeed*horizontalMultiplier*boost*.94
    local inherited=modules.KickCore.GetInheritedVelocity(character,nil)
    local keeperReach=keeper and modules.Dive.GetDistance(keeper.Character)or 0
    local contactReach=modules.Dive.Constants.SaveReachStuds
    local function flightTime(distance,shotSpeed)
        if damping<.0001 then return distance/shotSpeed end
        return -math.log(math.max(.02,1-distance*damping/shotSpeed))/damping
    end
    local function difficulty(candidate)
        if not keeper then return 0 end
        local segment=candidate-origin
        local horizontal=Vector3.new(segment.X,0,segment.Z)
        if horizontal.Magnitude<.01 then return 0 end
        local shotSpeed=math.max(20,speed+inherited:Dot(horizontal.Unit))
        local depth=segment:Dot(mouth.Forward)
        local keeperDepth=(keeper.Root.Position-origin):Dot(mouth.Forward)
        local fraction=math.abs(depth)>.01 and math.clamp(keeperDepth/depth,.05,1)or 1
        local arrival=flightTime(horizontal.Magnitude*fraction,shotSpeed)
        local fullFlight=math.max(.05,flightTime(horizontal.Magnitude,shotSpeed))
        local intercept=origin+segment*fraction
        local verticalSpeed=(candidate.Y-origin.Y+.5*gravity*fullFlight*fullFlight)/fullFlight
        intercept=Vector3.new(intercept.X,origin.Y+verticalSpeed*arrival-.5*gravity*arrival*arrival,intercept.Z)
        local predicted=keeper.Root.Position+keeper.Root.AssemblyLinearVelocity*math.min(arrival,.35)
        local offset=intercept-predicted
        local horizontalGap=Vector3.new(offset.X,0,offset.Z).Magnitude
        local lateralVelocity=keeper.Root.AssemblyLinearVelocity:Dot(mouth.Lateral)
        local reverseDelay=lateralVelocity*offset:Dot(mouth.Lateral)<0 and math.min(.12,math.abs(lateralVelocity)*.006)or 0
        local available=math.max(0,arrival-.14-reverseDelay)
        local reachable=modules.Dive.GetTravel(available,keeperReach)+contactReach
        local needed=math.max(0,horizontalGap-contactReach)
        local diveTime=modules.Dive.GetCurveSecondsForTravel(math.min(needed,keeperReach),keeperReach)
        local aboveReach=math.max(0,intercept.Y-predicted.Y-modules.Dive.Constants.MaximumSaveHeight)
        return (horizontalGap-reachable)*2+(diveTime-available)*8+aboveReach*2
    end
    local best,bestScore
    local ranked={}
    local randomizer=config.ShotRandomizer and Random.new(state.ShotRandomSeed or 1)
    for _,fraction in ipairs({-.95,.95,-.72,.72,-.45,.45,0})do
        for _,height in ipairs({low,low+(high-low)*.25,middle,low+(high-low)*.75,high})do
            local offset=randomizer and randomizer:NextNumber(-1.5,1.5)or 0
            local candidate=point(math.clamp(width*fraction+offset,-width,width),height)
            local score=difficulty(candidate)
            score-=math.abs(fraction)^4*.35
            score-=math.abs(height-middle)*.04
            if state.LastShotTarget and os.clock()-(state.LastShotAt or 0)<12 then
                score-=math.max(0,1-(candidate-state.LastShotTarget).Magnitude/8)*(randomizer and 8 or .5)
            end
            if randomizer then score+=randomizer:NextNumber(-1,1)end
            local segment=candidate-origin
            local length=math.max(segment:Dot(segment),1)
            for _,actor in ipairs(state.Actors)do
                if actor.Team==team and not actor.Keeper and actor.Root.Parent then
                    local alpha=math.clamp((actor.Root.Position-origin):Dot(segment)/length,0,1)
                    local travel=flightTime(segment.Magnitude*alpha,math.max(20,speed))
                    local predicted=actor.Root.Position+actor.Root.AssemblyLinearVelocity*math.min(travel,.3)
                    local distance=(predicted-(origin+segment*alpha)).Magnitude
                    score-=math.max(0,5-distance)*2
                end
            end
            ranked[#ranked+1]={Target=candidate,Score=score}
            if not bestScore or score>bestScore then best,bestScore=candidate,score end
        end
    end
    table.sort(ranked,function(a,b)return a.Score>b.Score end)
    state.ShotCandidates=ranked
    return best or placements.Center,goal
end
local function select_flick_shot()
    local goal,team=goal_for(false)
    local root=local_root()
    if not goal or not root or not within_shoot_range(goal) then return nil end
    local mouth=get_mouth(goal)
    if not mouth then return nil end
    local keeper
    for _,actor in ipairs(state.Actors)do
        if actor.Keeper and actor.Root.Parent and (actor.Team==team or team=="Practice")then
            keeper=actor
            break
        end
    end
    local predicted=keeper and keeper.Root.Position+keeper.Root.AssemblyLinearVelocity*.18
    local reference=predicted or root.Position
    local side=(reference-mouth.PlanePosition):Dot(mouth.Lateral)>=0 and -1 or 1
    local clearance=shot_clearance()
    local width=math.max(0,mouth.HalfWidth-clearance)
    local low=mouth.BottomY+clearance
    local middle=(mouth.BottomY+mouth.TopY)*.5
    local position=mouth.PlanePosition+mouth.Lateral*side*width
    local height=low
    if predicted and math.abs(middle-predicted.Y)*1.3>math.abs(low-predicted.Y)+.4 then height=middle end
    return safe_shot_target(Vector3.new(position.X,height,position.Z),mouth),goal,side
end

local function best_teammate(require_call)
    local root = local_root()
    local goal = goal_for(false)
    if not root then return nil end
    if require_call and (not state.PassCaller or os.clock()>(state.PassCallUntil or 0)) then return nil end
    local best, best_score = nil, -math.huge
    for _, actor in state.Actors do
        if actor.Friendly and actor.Root.Parent and not actor.Character:GetAttribute("Ragdolled")
            and (not require_call or actor.UserId==state.PassCaller) then
            local ok_target,assisted=pcall(modules.AssistedPass.GetTargetPosition,actor.Character)
            local destination=ok_target and typeof(assisted)=="Vector3"and assisted or actor.Root.Position
            local distance = (destination - root.Position).Magnitude
            if distance >= 8 and distance <= config.PassRange then
                local clearance = math.huge
                local segment=Vector3.new(destination.X-root.Position.X,0,destination.Z-root.Position.Z)
                local flight=segment.Magnitude/math.max(35,modules.Shoot.Constants.Shot.MinimumSpeed)
                for _, enemy in state.Actors do
                    if not enemy.Friendly and enemy.Root.Parent and enemy.Character~=actor.Character then
                        local relative=Vector3.new(enemy.Root.Position.X-root.Position.X,0,enemy.Root.Position.Z-root.Position.Z)
                        local velocity=Vector3.new(enemy.Root.AssemblyLinearVelocity.X,0,enemy.Root.AssemblyLinearVelocity.Z)-segment/flight
                        local divisor=velocity:Dot(velocity)
                        local time=divisor>1e-6 and math.clamp(-relative:Dot(velocity)/divisor,0,flight)or 0
                        clearance=math.min(clearance,(relative+velocity*time).Magnitude)
                    end
                end
                local blocked=config.SafePass and clearance<config.PassClearance
                local progress = goal and ((root.Position - goal.Position).Magnitude - (actor.Root.Position - goal.Position).Magnitude) or 0
                local score = math.min(clearance,40)*1.4 + progress * 0.4 - distance * 0.12
                if score > best_score then best, best_score = actor, score state.PassLob=blocked end
            end
        end
    end
    return best
end

local function enemy_near(position, distance)
    local best
    for _, actor in state.Actors do
        if not actor.Friendly and actor.Team and actor.Root.Parent and not actor.Character:GetAttribute("Ragdolled") then
            local d = (actor.Root.Position - position).Magnitude
            if d < distance then best, distance = actor, d end
        end
    end
    return best, distance
end

local function dribble_tap()
    if is_goalkeeper()or not owns_ball()or modules.Dodge.IsDribbling()or modules.Controls.IsOnCooldown("Dribble")then return false end
    local character=local_player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or not modules.CharacterControllers.IsLanded(character,humanoid)then return false end
    local input=modules.Controls.CreateInput("Dribble")
    if not input then return false end
    local ok=pcall(modules.Dodge.HandleInputBegan,input,false)
    pcall(modules.Dodge.HandleInputEnded,input)
    return ok and modules.Dodge.IsDribbling()
end

local function dribble_path_hits(root,enemy,forward,elapsed,shown,starts,ends,lag)
    local slide=modules.SlideTackle
    local hitboxes=modules.Hitboxes
    local box=hitboxes.SlideTackle
    local grown={Size=box.Size+Vector3.new(3,0,3),CFrameOffset=box.CFrameOffset,Shape=box.Shape}
    local frame={CFrame=enemy.Root.CFrame}
    local travel=slide.GetTravel(shown,enemy.Character)
    local velocity=root.AssemblyLinearVelocity
    local from=root.Position+velocity*(starts-lag)-forward*(slide.GetTravel(elapsed+starts,enemy.Character)-travel)
    if hitboxes.ContainsPoint(frame,grown,from) then return true end
    for step=1,4 do
        local t=starts+(ends-starts)*step/4
        local to=root.Position+velocity*(t-lag)-forward*(slide.GetTravel(elapsed+t,enemy.Character)-travel)
        if hitboxes.GetSegmentEnterAlpha(frame,grown,from,to)~=nil then return true end
        from=to
    end
    return false
end

local function dribble_direction(root,enemy)
    local facing=enemy.Root.CFrame.LookVector
    local forward=Vector3.new(facing.X,0,facing.Z)
    if forward.Magnitude<.01 then return nil end
    local lateral=Vector3.new(-forward.Z,0,forward.X).Unit
    local offset=root.Position-enemy.Root.Position
    local side=offset:Dot(lateral)
    if math.abs(side)<.1 and state.ReadManualMove then
        local move=state.ReadManualMove(local_player.Character)
        if typeof(move)=="Vector3"then side=move:Dot(lateral)end
    end
    return lateral*(side<0 and -1 or 1)
end

local function dribble_threat(root,enemy,now)
    local character=enemy.Character
    local their_root=enemy.Root
    if not character.Parent or not their_root.Parent or enemy.Friendly or character:GetAttribute("Ragdolled") then
        state.DribbleThreats[character]=nil
        return false
    end
    local slide=modules.SlideTackle
    local until_time=slide.GetSlidingUntil(character)
    state.DribbleProbe.Character=character
    local charging=modules.ActionCharge.IsCharging(state.DribbleProbe)==true
    local mark=state.DribbleThreats[character]
    local released=type(mark)=="number" and now<mark
    local chargedThreat=extensions and extensions.ChargedKickThreat(enemy,charging,timing and timing.Lead()or 0)
    if not until_time and not charging and not released and not chargedThreat then
        state.DribbleThreats[character]=nil
        return false
    end
    local delta=root.Position-their_root.Position
    local horizontal=Vector3.new(delta.X,0,delta.Z)
    local distance=horizontal.Magnitude
    if distance>config.DribbleRange or distance<.01 then return false end
    local ping=state.DribblePing or 0
    local delivery=timing and timing.Lead()or ping
    local display=timing and timing.Display(character)or 0
    local lead=math.clamp(delivery+display+.08,.08,.38)
    if type(until_time)=="number" then
        local constants=slide.Constants
        local elapsed=math.max(0,workspace:GetServerTimeNow()-until_time+constants.TotalMotionSeconds)
        local shown=math.max(0,elapsed-math.min(display,.2))
        local starts=math.max(0,constants.HitboxDelaySeconds-elapsed)
        local ends=math.min(lead,constants.HitboxDelaySeconds+constants.HitboxSeconds+(constants.CounterHitGraceSeconds or 0)-elapsed)
        if starts<=ends then
            local forward=slide.GetFlatForward(their_root)
            if forward then
                local travelDelta=slide.GetTravel(shown+lead,enemy.Character)-slide.GetTravel(shown,enemy.Character)
                local relativeVelocity=root.AssemblyLinearVelocity-forward*(travelDelta/math.max(lead,.01))
                local future=horizontal+Vector3.new(relativeVelocity.X,0,relativeVelocity.Z)*lead
                local touching=elapsed>=constants.HitboxDelaySeconds and elapsed<=constants.HitboxDelaySeconds+constants.HitboxSeconds
                    and slide.IsInsideHitbox(their_root,root.Position)
                if field_rules.MovingAway(distance,future.Magnitude,horizontal:Dot(relativeVelocity),touching)then return false end
            end
            if forward and dribble_path_hits(root,enemy,forward,elapsed,shown,starts,ends,0) then return dribble_direction(root,enemy)end
            if forward and ping>0 and dribble_path_hits(root,enemy,forward,elapsed,shown,starts,ends,ping) then return dribble_direction(root,enemy)end
        end
    end
    if chargedThreat then
        local velocity=their_root.AssemblyLinearVelocity
        local kicker=their_root.Position+velocity*math.min(ping+.1,.3)
        local facing=Vector3.new(their_root.CFrame.LookVector.X,0,their_root.CFrame.LookVector.Z)
        if facing.Magnitude>.01 then
            local frame={CFrame=CFrame.lookAt(kicker,kicker+facing.Unit)}
            local box=modules.Hitboxes.Kick
            local grown={Size=box.Size+Vector3.new(3,0,3),CFrameOffset=box.CFrameOffset,Shape=box.Shape}
            local from=root.Position
            local to=from+(root.AssemblyLinearVelocity-velocity)*lead
            if modules.Hitboxes.ContainsPoint(frame,grown,from)
                or modules.Hitboxes.GetSegmentEnterAlpha(frame,grown,from,to)~=nil then return dribble_direction(root,enemy)end
        end
    end
    return false
end

local function dribble_step(root)
    if is_goalkeeper()then return end
    local now=os.clock()
    if state.LateCancelPending then return end
    if now<(state.NextDribbleAt or 0) or modules.Dodge.IsDribbling() then return end
    state.DribblePing=timing and timing.Lead()or 0
    for _,enemy in ipairs(state.Actors)do
        if not enemy.Friendly and enemy.Root.Parent
            and(enemy.Root.Position-root.Position).Magnitude<=config.DribbleRange+3 then
            local direction=dribble_threat(root,enemy,now)
            if direction then
                state.DribbleDirection=direction
                state.AutomaticDribble=true
                local ok,started=pcall(dribble_tap)
                state.AutomaticDribble=false
                state.DribbleDirection=nil
                if not ok then state.Errors["auto dribble"]=tostring(started)end
                if ok and started then
                    state.NextDribbleAt=now+.08
                    state.ShotInput=nil state.AutoShot=false state.FullChargeAt=nil
                    state.PassInput=nil state.PassTarget=nil state.PassPoint=nil
                    state.FeintActive=false state.FeintCommitted=false
                    state.CommittedShotAt=nil state.CommittedShotVelocity=nil
                else
                    state.NextDribbleAt=now+.04
                end
                return
            end
        end
    end
end

local function tackle_intercept(root,enemy,automatic)
    if not enemy or enemy.Friendly or not enemy.Root.Parent or not enemy.Character.Parent
        or enemy.Character:GetAttribute("Ragdolled")or enemy.Character:GetAttribute("Dribbling")then return nil end
    local range=is_goalkeeper()and config.KeeperTackleRange or config.TackleRange
    if(enemy.Root.Position-root.Position).Magnitude>range then return nil end
    local slide=modules.SlideTackle
    local constants=slide.Constants
    local first=constants.HitboxDelaySeconds
    local last=first+constants.HitboxSeconds
    local velocity=enemy.Root.AssemblyLinearVelocity
    if velocity.Magnitude>45 then velocity=velocity.Unit*45 end
    local ping=timing and timing.Lead()or state.DribblePing or 0
    local position=enemy.Root.Position+velocity*math.min(ping,.2)
    if automatic then
        local distance=Vector3.new(position.X-root.Position.X,0,position.Z-root.Position.Z).Magnitude
        local extent=modules.Hitboxes.SlideTackle.Size.Magnitude*.5
        local totalReach=slide.GetTravel(last,local_player.Character)+extent
        if distance>totalReach then return nil end
        local offset=position-root.Position
        if offset.Magnitude>.01 then
            local away=velocity:Dot(offset.Unit)
            if distance+math.max(0,away)*first>totalReach then return nil end
        end
    end
    local best,bestTime
    local fast=velocity.Magnitude>25
    local samples=fast and 12 or 8
    local leads=fast and {first,first+(last-first)*.25,(first+last)*.5,first+(last-first)*.75,last}
        or {first,(first+last)*.5,last}
    for _,lead in leads do
        local direction=flat(position+velocity*lead-root.Position)
        if direction then
            local frame={CFrame=CFrame.lookAt(root.Position,root.Position+direction)}
            local previous=position+velocity*first-direction*slide.GetTravel(first,local_player.Character)
            for i=1,samples do
                local t=first+(last-first)*i/samples
                local point=position+velocity*t-direction*slide.GetTravel(t,local_player.Character)
                local alpha=modules.Hitboxes.GetSegmentEnterAlpha(frame,modules.Hitboxes.SlideTackle,previous,point)
                if alpha then
                    local time=t-(last-first)/samples*(1-alpha)
                    if not bestTime or time<bestTime then best,bestTime=direction,time end
                    break
                end
                previous=point
            end
        end
    end
    if not best and not automatic and config.TackleMode=="Blatant"then best=flat(position+velocity*.2-root.Position)end
    return best,bestTime
end

local function tackle_steering(root,enemy,elapsed)
    local constants=modules.SlideTackle.Constants
    local endAt=constants.HitboxDelaySeconds+constants.HitboxSeconds+(constants.CounterHitGraceSeconds or 0)
    if not state.Alive or config.TackleMode~="Blatant"or elapsed>endAt or owns_ball()
        or not enemy or enemy.Friendly or not enemy.Root.Parent or not enemy.Character.Parent
        or enemy.Character:GetAttribute("Ragdolled")then return nil end
    local owner=modules.Renderer.GetOwnedUserId()
    if owner and owner~=enemy.UserId and not enemy.ClosestTackle then return nil end
    if elapsed>=constants.HitboxDelaySeconds and modules.SlideTackle.IsInsideHitbox(root,enemy.Root.Position)then return nil end
    local velocity=enemy.Root.AssemblyLinearVelocity
    if velocity.Magnitude>45 then velocity=velocity.Unit*45 end
    local lead=math.clamp(constants.HitboxDelaySeconds-elapsed,.03,.2)
    local predicted=enemy.Root.Position+velocity*lead
    if not is_goalkeeper()then
        local remaining=modules.SlideTackle.GetTravel(endAt,local_player.Character)-modules.SlideTackle.GetTravel(elapsed,local_player.Character)
        local extent=modules.Hitboxes.SlideTackle.Size.Magnitude*.5
        local delta=predicted-root.Position
        if Vector3.new(delta.X,0,delta.Z).Magnitude>remaining+extent then return nil end
    end
    return flat(predicted-root.Position)
end

local function item_target()
    local camera = workspace.CurrentCamera
    local root = local_root()
    if not camera or not root then return nil end
    local center = camera.ViewportSize * modules.Reticle.GunScreenPosition
    local best, best_distance = nil, config.ItemAimFOV
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {local_player.Character, state.World}
    for _, actor in state.Actors do
        if not actor.Friendly and actor.Team and actor.Root.Parent then
            local position, visible = camera:WorldToViewportPoint(actor.Root.Position)
            local delta = (Vector2.new(position.X, position.Y) - center).Magnitude
            if visible and delta < best_distance and (actor.Root.Position - root.Position).Magnitude <= config.ESPDistance then
                local hit = workspace:Raycast(camera.CFrame.Position, actor.Root.Position - camera.CFrame.Position, params)
                if not hit or hit.Instance:IsDescendantOf(actor.Character) then
                    best, best_distance = actor, delta
                end
            end
        end
    end
    return best
end

local function shot_curve(target,charge)
    if state.SafeCurveOverride~=nil then return state.SafeCurveOverride end
    if state.PrivateEditor and state.PrivateEditor.Enabled then return state.PrivateEditor.CurveValue()end
    if state.MagnetSteal or not config.CurveShot or not within_shoot_range()
        or(state.FeintActive and not state.FeintCommitted)then return nil end
    if config.CurveSide=="Mine"then return state.NativeCurve end
    local root=local_root()
    local character=local_player.Character
    local goal=state.TargetGoal or goal_for(false)
    local mouth=goal and get_mouth(goal)
    if not root or not mouth or not character then return 0 end
    target=target or state.ShotProbeTarget or(state.FeintActive and state.FeintCommitted and state.FeintRealTarget or state.ShotTarget)
    if not shot_redirect_enabled()and not state.ShotProbeTarget then
        local camera=workspace.CurrentCamera
        local aim=camera and camera.CFrame.LookVector
        local denominator=aim and aim:Dot(mouth.Forward)
        if denominator and math.abs(denominator)>.01 then
            local distance=(mouth.PlanePosition-camera.CFrame.Position):Dot(mouth.Forward)/denominator
            if distance>0 then target=safe_shot_target(camera.CFrame.Position+aim*distance,mouth)end
        end
    end
    if not target then return 0 end
    local origin=root.Position
    local delta=target-origin
    local direction=flat(delta)
    local distance=Vector3.new(delta.X,0,delta.Z).Magnitude
    if not direction or distance<10 then return 0 end
    charge=charge or modules.Shoot.GetChargeSecondsFromAlpha(1,character)
    local scaled=modules.Shoot.GetPowerScaledCurve(1,charge,character)
    if not scaled or math.abs(scaled)<=1e-6 then return 0 end
    local power=modules.KickPowerups.GetMultiplier(character)
    local clock=os.clock()
    local cached=state.AdaptiveCurve
    if cached and clock-cached.At<.08 and cached.Side==config.CurveSide and cached.Power==power
        and math.abs(cached.Charge-charge)<.005 and(origin-cached.Origin).Magnitude<.4
        and(target-cached.Target).Magnitude<.25 then return cached.Value end
    local tuning=modules.Physics.GetCharacterTuning(character)
    local damping=math.max(0,tuning.AirDamping or 0)
    local constants=modules.Shoot.Constants.Kick or modules.KickCore.Constants
    local charge_constants=modules.KickPowerups.GetChargeConstants(character,constants)or constants
    local horizontal=modules.KickPowerups.GetVelocityMultipliers(power)
    local speeds=modules.Shoot.Constants.Shot
    local speed=modules.KickCore.GetChargedSpeed(speeds.MinimumSpeed,speeds.MaximumSpeed,charge,charge_constants,
        modules.KickCore.LaunchKinds and modules.KickCore.LaunchKinds.Kick,character)*horizontal
    if shot_boost_active()then speed*=config.ShotBoostMultiplier end
    local movement=modules.CharacterMotion.GetVelocity(character)or Vector3.zero
    speed=math.max(20,speed+modules.KickCore.GetInheritedVelocity(character,movement):Dot(direction))
    local flight=damping>.0001 and -math.log(math.max(.08,1-distance*damping/speed))/damping or distance/speed
    flight=math.clamp(flight,.08,2.8)
    local across=Vector3.yAxis:Cross(direction)
    local goalSide=(target-mouth.PlanePosition):Dot(across)
    local nearestKeeper,keeperDistance
    for _,actor in ipairs(state.Actors)do
        if actor.Keeper and actor.Root.Parent and not actor.Friendly then
            local gap=(actor.Root.Position-mouth.PlanePosition).Magnitude
            if not keeperDistance or gap<keeperDistance then nearestKeeper,keeperDistance=actor,gap end
        end
    end
    local sign=goalSide<0 and 1 or -1
    if nearestKeeper and keeperDistance<60 then
        local keeperSide=(target-nearestKeeper.Root.Position):Dot(across)
        if math.abs(keeperSide)>1 then
            sign=keeperSide>0 and -1 or 1
        end
    elseif math.abs(goalSide)<.5 then
        local yaw=flat(root.CFrame.LookVector)
        sign=yaw and yaw:Dot(across)>0 and -1 or 1
    end
    if config.CurveSide=="Left"then sign=1 elseif config.CurveSide=="Right"then sign=-1 end
    local incidence=1-math.abs(direction:Dot(mouth.Forward))
    local desired=distance*(.018+.045*incidence)+math.min(math.abs(goalSide)*.09,1.8)
    if nearestKeeper and keeperDistance<60 then
            local velocity=nearestKeeper.Root.AssemblyLinearVelocity
            local moving=velocity:Dot(across)
            local away=(target-nearestKeeper.Root.Position):Dot(across)
            if moving*away<0 then desired+=math.min(math.abs(moving)*flight*.12,1.5)end
    end
    desired=math.clamp(desired,.15,math.max(.3,math.min(6,mouth.HalfWidth*.38)))
    desired*=field_rules.CurveScale(distance)
    local baseSpin=modules.KickCore.GetSideSpin(character,movement,0)or 0
    local fullSpin=(modules.KickCore.GetSideSpin(character,movement,scaled)or 0)-baseSpin
    local velocity=direction*speed+Vector3.new(0,math.abs(tuning.Gravity.Y)*flight*.5,0)
    local function bend(amount)
        local spin=Vector3.new(0,baseSpin+fullSpin*sign*amount,0)
        local middle=modules.Physics.GetAirFlight(origin,velocity,spin,flight*.5,tuning)
        local finish=modules.Physics.GetAirFlight(origin,velocity,spin,flight,tuning)
        if typeof(middle)~="Vector3"or typeof(finish)~="Vector3"then return 0 end
        return math.abs((middle-(origin+finish)*.5):Dot(across))
    end
    local low,high=0,1
    if math.abs(fullSpin)>.001 and bend(1)>desired then
        for _=1,7 do local middle=(low+high)*.5 if bend(middle)<desired then low=middle else high=middle end end
    elseif math.abs(fullSpin)<=.001 then high=0 end
    local amount=sign*(low+high)*.5
    if high==1 and low==0 then amount=sign end
    if config.CurveSide=="Auto"then
        local depth=math.abs((origin-mouth.PlanePosition):Dot(mouth.Forward))
        amount=math.clamp(amount,-.35,.35)*math.clamp((depth-8)/32,0,1)^2
    end
    state.AdaptiveCurve={At=clock,Origin=origin,Target=target,Charge=charge,Power=power,Side=config.CurveSide,Value=amount}
    return amount
end

local feint_random=Random.new()
local feint_patterns={
    {Vector2.new(-1,0),Vector2.new(.7,.12),Vector2.zero},
    {Vector2.new(1,.1),Vector2.new(-.6,-.12),Vector2.zero},
    {Vector2.new(-.8,0),Vector2.new(.65,.1),Vector2.new(-.35,0),Vector2.zero},
    {Vector2.new(-.65,.8),Vector2.new(.65,-.5),Vector2.zero},
    {Vector2.new(-.7,.6),Vector2.new(.55,-.4),Vector2.zero},
    {Vector2.new(.7,-.45),Vector2.new(.25,.55),Vector2.new(-.4,.15),Vector2.zero},
    {Vector2.new(-.25,-.6),Vector2.new(.6,.4),Vector2.new(.15,-.2),Vector2.zero}}
local function begin_shot_feint()
    if state.PrivateEditor and state.PrivateEditor.Enabled then state.FeintActive=false state.FeintPrepared=nil return end
    state.FeintCommitted=false
    local prepared=state.FeintPrepared
    if prepared==nil then prepared=feint_random:NextNumber()<math.clamp(config.FeintChance,0,100)/100 end
    state.FeintPrepared=nil
    state.FeintActive=config.FeintShot and not config.SpinShot and within_shoot_range()and prepared==true
    state.FeintRealTarget=state.FeintActive and(state.ShotTarget or select_shot())or nil
    state.FeintStartedAt=os.clock()
    state.FeintPath=nil state.FeintBaseAim=nil state.FeintBaseTarget=nil state.FeintBlatantAim=nil
    if state.FeintActive then
        local index=feint_random:NextInteger(1,#feint_patterns-(state.LastFeintPattern and 1 or 0))
        if state.LastFeintPattern and index>=state.LastFeintPattern then index+=1 end
        state.LastFeintPattern=index
        local path={}
        local mirror=feint_random:NextInteger(0,1)==0 and -1 or 1
        local stretch=feint_random:NextNumber(.6,1)
        local height=feint_random:NextNumber(.5,1)
        local clock=0
        for i,point in feint_patterns[index]do
            local offset=i==#feint_patterns[index]and Vector2.zero or Vector2.new(
                point.X*mirror*stretch+feint_random:NextNumber(-.07,.07),point.Y*height+feint_random:NextNumber(-.06,.06))
            path[#path+1]={Offset=offset,At=clock}
            clock+=feint_random:NextNumber(.7,1.3)
        end
        local maximum=path[#path].At
        for _,point in path do point.At=.18+.82*point.At/maximum end
        table.insert(path,1,{Offset=path[1].Offset,At=0})
        state.FeintPath=path
        state.FeintDuration=config.FeintDelay and math.clamp(tonumber(config.FeintTime)or 1,.6,1.6)
            or math.max(.08,(modules.KickCore.Constants.MaximumChargeSeconds-(modules.KickCore.Constants.AimLockSeconds or .1))*.9)
        state.FeintHoldUntil=config.FeintDelay and(state.FeintStartedAt+state.FeintDuration)or nil
        local constants=modules.KickPowerups.GetChargeConstants(local_player.Character,modules.KickCore.Constants)
        if not config.FeintDelay then
            state.FeintDuration=math.max(.08,constants.MaximumChargeSeconds-(constants.AimLockSeconds or .1)-.025)
        end
        if feintStyles then state.ActiveFeintMode=feintStyles.Begin()else state.ActiveFeintMode=config.FeintMode end
        if not state.ActiveFeintMode then state.FeintActive=false state.FeintHoldUntil=nil end
    else
        state.FeintHoldUntil=nil
    end
    state.ShotSolution=nil
end
local function shot_target()
    if state.PrivateEditor and state.PrivateEditor.Enabled then return state.PrivateEditor.FinalTarget()end
    if state.SpinShotTarget then return state.SpinShotTarget end
    if state.FeintActive and state.FeintStyleTarget then return state.FeintStyleTarget end
    if state.VolleyTarget then return state.VolleyTarget end
    if not within_shoot_range()then return nil end
    if state.FlickVolley and state.FlickShotTarget then return state.FlickShotTarget end
    if state.LockedShotTarget then return state.LockedShotTarget end
    if not config.FeintShot or not state.FeintActive then return state.ShotTarget end
    local goal=state.TargetGoal or goal_for(false)
    local mouth=goal and get_mouth(goal)
    if not mouth then return state.ShotTarget end
    local real=safe_shot_target(state.FeintRealTarget or state.ShotTarget or mouth.PlanePosition,mouth)
    return real
end

local function begin_shot_flick()
    state.FlickAttemptAt=os.clock()
    if not config.FlickShot or state.FlickVolley or not can_act() or not owns_ball()or is_goalkeeper()or not within_shoot_range()then return false end
    if not modules.Controls.IsRainbowFlickUnlocked()or modules.Controls.IsOnCooldown("RainbowFlick")then return false end
    if not state.NativeFlick then
        for _,callback in ipairs(getgc(true))do
            if type(callback)=="function"and debug.info(callback,"n")=="beginRainbowFlick"
                and debug.info(callback,"s")=="ReplicatedStorage.Client.Gameplay.Gameplay"then
                state.NativeFlick=callback
                break
            end
        end
    end
    if not state.NativeFlick then return false end
    local ok,result=pcall(state.NativeFlick)
    if not ok or result~=Enum.ContextActionResult.Sink
        or not modules.RainbowFlick.GetWindingUpUntil(local_player)then return false end
    state.FlickPending=os.clock()+1.5
    state.FlickTriggeredAt=os.clock()
    state.FlickJiggleStarted=os.clock()
    local _,_,side=select_flick_shot()
    state.FlickJiggleSide=side
    return true
end

local raw_velocity_native=modules.Shoot.GetVelocity
local function shot_boundary()
    local ok,boundary=pcall(modules.ChargePreview.GetChargeBoundaryWorld,local_player)
    if ok and boundary then return boundary end
    local _,fallback=modules.Renderer.GetAuthoritativeMovementState()
    return fallback
end
local function raw_velocity(character,...)
    local args=table.pack(...)
    if character==local_player.Character then
        local boundary=shot_boundary()
        if boundary and typeof(args[3])=="Vector3"then
            args[3]=modules.Physics.GetContainedGroundPosition(args[3],modules.Physics.BallRadius,boundary)
        end
    end
    return raw_velocity_native(character,table.unpack(args,1,args.n))
end
local function launch_position(pass_type,aim,charge)
    local character=local_player.Character
    if character then
        local position=modules.Carry.GetLaunchPosition(character,pass_type,aim,false,charge)
        local boundary=shot_boundary()
        if position and boundary then return modules.Physics.GetContainedGroundPosition(position,modules.Physics.BallRadius,boundary)end
        return position
    end
end

local raw_spin=modules.Shoot.GetSpin

local function pivot_crossing(origin,velocity,spin,plane,normal,tuning)
    local previous=origin
    local distance=(origin-plane):Dot(normal)
    if distance<=0 then return nil end
    for step=1,120 do
        local position=modules.Physics.GetAirFlight(origin,velocity,spin,step*.05,tuning)
        if typeof(position)~="Vector3" then return nil end
        local remaining=(position-plane):Dot(normal)
        if remaining<=0 then
            local alpha=distance/(distance-remaining)
            return previous:Lerp(position,alpha),(step-1+alpha)*.05
        end
        if position.Y<plane.Y-15 then return nil end
        previous,distance=position,remaining
    end
    return nil
end

local function pivot_entry(origin,velocity,spin,goal,boundary)
    if not boundary or not goal then return nil end
    local now=modules.Clock.GetSmoothedServerTime()
    local ball=modules.Physics.NewState(origin,velocity,modules.Physics.BallRadius,now,spin)
    ball.LastKickerUserId=local_player.UserId
    return modules.Physics.GetFirstBoxEntry(ball,boundary,goal,now,6,true)
end

local function pivot_solve_once(target,charge,initial_aim,goal,mouth,requested)
    local character=local_player.Character
    local core=modules.KickCore
    local shoot=modules.Shoot
    local powerups=modules.KickPowerups
    local physics=modules.Physics
    if not character or not goal or not mouth then return nil end
    local origin=launch_position("Shot",initial_aim,charge)
    if not origin then return nil end
    local normal=mouth.Forward
    local plane=mouth.PlanePosition
    if (origin-plane):Dot(normal)<0 then normal=-normal end
    local wanted=target-normal*(target-plane):Dot(normal)
    local movement=modules.CharacterMotion.GetVelocity(character) or Vector3.zero
    local ok_reported,reported=pcall(core.SanitizeReportedVelocity,movement)
    if not ok_reported or typeof(reported)~="Vector3" then reported=Vector3.zero end
    local multiplier=powerups.GetMultiplier(character)
    local horizontal,vertical=powerups.GetVelocityMultipliers(multiplier)
    local native_constants=shoot.Constants.Kick or core.Constants
    local charge_constants=powerups.GetChargeConstants(character,native_constants) or native_constants
    local scaled=shoot.GetPowerScaledCurve(1,charge,character)
    local move_spin=core.GetSideSpin(character,reported) or 0
    local curved_spin=(core.GetSideSpin(character,reported,scaled) or 0)-move_spin
    local neutral=math.abs(curved_spin)>1e-6 and -move_spin/curved_spin or 0
    local eye=type(initial_aim)=="table" and typeof(initial_aim.Origin)=="Vector3" and initial_aim.Origin or origin+Vector3.new(0,6,0)
    local airborne=type(initial_aim)=="table" and initial_aim.IsAirborne==true
    local tuning=physics.GetCharacterTuning(character)
    local gravity=math.abs(tuning.Gravity.Y)
    local damping=tuning.AirDamping or .5
    local shot=shoot.Constants.Shot
    local solve_speed=core.GetChargedSpeed(shot.MinimumSpeed,shot.MaximumSpeed,native_constants.MaximumChargeSeconds,native_constants,core.LaunchKinds and core.LaunchKinds.Kick,character)
    local speed=core.GetChargedSpeed(shot.MinimumSpeed,shot.MaximumSpeed,charge,charge_constants,core.LaunchKinds and core.LaunchKinds.Kick,character)
    local inherited=core.GetInheritedVelocity(character,reported)
    local maximum_tangent=math.tan(math.rad(shot.MaximumLaunchAngleDegrees))*horizontal/vertical
    local base=flat(wanted-origin)
    if not base then return nil end
    local boundary=shot_boundary()
    local lobby=workspace:FindFirstChild("Lobby")
    if lobby and goal:IsDescendantOf(lobby) then boundary=modules.PracticeBoundary.GetIfReady() or boundary end
    local function ray_for(direction,tangent)
        local length=math.sqrt(1+tangent*tangent)
        local drift=(direction*(solve_speed/length)+direction*inherited:Dot(direction))*horizontal
        local rise=solve_speed*tangent/length*vertical
        local function slope(time)
            local point=origin+drift*physics.GetDampedTravel(1,damping,time)+Vector3.new(0,rise*time-.5*gravity*time*time,0)-eye
            local ahead=point:Dot(direction)
            return ahead>1e-3 and point.Y/ahead or -math.huge
        end
        local low,high=0,rise/gravity
        for _=1,16 do
            local a,b=low+(high-low)/3,high-(high-low)/3
            if slope(a)<slope(b) then low=a else high=b end
        end
        local peak=slope((low+high)*.5)
        if peak==-math.huge then return nil end
        local ray=(direction+Vector3.new(0,peak,0)).Unit
        return {Origin=eye,Direction=ray,CameraCFrame=CFrame.lookAt(eye,eye+ray),IsAirborne=airborne}
    end
    local radius=physics.BallRadius
    local best_fallback
    for attempt=0,3 do
        local desired=attempt==3 and 0 or requested*.5^attempt
        if requested==0 and attempt>0 then break end
        local candidate_curve=math.clamp(desired+neutral,-1,1)
        local seed=shoot.GetTargetShotDirection(origin,wanted,speed,inherited,horizontal,vertical,base,tuning)
        local tangent=maximum_tangent
        if typeof(seed)=="Vector3" then
            local seed_flat=Vector3.new(seed.X,0,seed.Z)
            if seed_flat.Magnitude>1e-4 then tangent=math.clamp(seed.Y/seed_flat.Magnitude,0,maximum_tangent) end
        end
        local distFlat=Vector3.new(wanted.X-origin.X,0,wanted.Z-origin.Z).Magnitude
        local yaw=desired~=0 and distFlat>1 and -math.sign(desired)*math.clamp(math.atan2(math.abs(desired)*4.5,distFlat),0,.35)or 0
        local function cast(at_yaw,at_tangent)
            local direction=CFrame.fromAxisAngle(Vector3.yAxis,at_yaw):VectorToWorldSpace(base)
            local aim=ray_for(direction,at_tangent)
            if not aim then return nil end
            local velocity=raw_velocity(character,charge,aim,origin,horizontal,vertical,reported,nil,direction,nil,nil,nil,candidate_curve)
            if typeof(velocity)~="Vector3" then return nil end
            local spin=raw_spin(character,velocity,reported,candidate_curve,charge)
            local crossing,time=pivot_crossing(origin,velocity,spin,plane,normal,tuning)
            return crossing,time,aim,direction,velocity,spin
        end
        local good,step,last_error
        for _=1,10 do
            local crossing,time,aim,direction,velocity,spin=cast(yaw,tangent)
            if aim and desired~=0 and spin.Y*requested<=0 then break end
            if not crossing then
                if good then
                    step*=.5
                    yaw,tangent=good[1]+step.X,math.clamp(good[2]+step.Y,0,maximum_tangent)
                elseif tangent<maximum_tangent then
                    tangent=math.min(tangent+(maximum_tangent-tangent)*.5+.05,maximum_tangent)
                else break end
                continue
            end
            local error=wanted-crossing
            if good and last_error and error.Magnitude>last_error then
                step*=.5
                yaw,tangent=good[1]+step.X,math.clamp(good[2]+step.Y,0,maximum_tangent)
                continue
            end
            last_error=error.Magnitude
            if error.Magnitude<=.25 then
                local inside=math.abs((crossing-plane):Dot(mouth.Lateral))<=mouth.HalfWidth-radius-.35
                    and crossing.Y>=mouth.BottomY+radius+.25 and crossing.Y<=mouth.TopY-radius-.35
                if inside and pivot_entry(origin,velocity,spin,goal,boundary) then
                    return aim,velocity,origin,direction,candidate_curve
                end
                break
            end
            local lateral=Vector3.yAxis:Cross(normal)
            local tilt=tangent<maximum_tangent-.005 and .005 or -.005
            local turned=cast(yaw+.005,tangent)
            local lifted=cast(yaw,tangent+tilt)
            if not turned or not lifted then break end
            local a,b=(turned-crossing):Dot(lateral)/.005,(lifted-crossing):Dot(lateral)/tilt
            local c,d=(turned-crossing).Y/.005,(lifted-crossing).Y/tilt
            local determinant=a*d-b*c
            if math.abs(determinant)<1e-9 then break end
            local miss_l,miss_h=error:Dot(lateral),error.Y
            step=Vector2.new((d*miss_l-b*miss_h)/determinant,(a*miss_h-c*miss_l)/determinant)
            if tangent>=maximum_tangent-1e-6 and step.Y>0 then
                if math.abs(miss_l)<.5 then
                    if desired==0 and math.abs((crossing-plane):Dot(mouth.Lateral))<=mouth.HalfWidth-radius
                        and crossing.Y>=mouth.BottomY+radius and crossing.Y<=mouth.TopY-radius then
                        best_fallback={aim,velocity,origin,direction,candidate_curve,spin}
                    end
                    break
                end
                step=Vector2.new(miss_l/a,0)
            end
            local scale=math.min(1,.3/math.max(math.abs(step.X),1e-9),.2/math.max(math.abs(step.Y),1e-9))
            step*=scale
            good={yaw,tangent}
            yaw,tangent=yaw+step.X,math.clamp(tangent+step.Y,0,maximum_tangent)
        end
    end
    if best_fallback and pivot_entry(best_fallback[3],best_fallback[2],best_fallback[6],goal,boundary) then
        return best_fallback[1],best_fallback[2],best_fallback[3],best_fallback[4],best_fallback[5]
    end
    return nil
end

local function pivot_solve(target,charge,initial_aim,goal,mouth)
    local requested=shot_curve(target,charge) or 0
    local signs=requested~=0 and {requested,0}or {0}
    for _,curve in ipairs(signs)do
        local ok,aim,velocity,origin,direction,applied=pcall(pivot_solve_once,target,charge,initial_aim,goal,mouth,curve)
        if ok and aim then return aim,velocity,origin,direction,applied end
        if not ok then state.Errors["pivot shot"]=tostring(aim) end
    end
    if true then
        local center=mouth.PlanePosition
        local fallback=Vector3.new(center.X,math.clamp(target.Y,mouth.BottomY+shot_clearance(),
            mouth.BottomY+(mouth.TopY-mouth.BottomY)*.45),center.Z)
        local ok,aim,velocity,origin,direction,applied=pcall(pivot_solve_once,fallback,charge,initial_aim,goal,mouth,0)
        if ok and aim then return aim,velocity,origin,direction,applied end
    end
    return nil
end

local function predict_shot_crossing(origin,velocity,charge,goal,applied_curve,reported)
    local _,boundary=modules.Renderer.GetAuthoritativeMovementState()
    local lobby=workspace:FindFirstChild("Lobby")
    if goal and lobby and goal:IsDescendantOf(lobby)then
        boundary=modules.PracticeBoundary.GetIfReady()or boundary
    end
    if not boundary or not goal then return nil end
    local now=modules.Clock.GetSmoothedServerTime()
    local spin=raw_spin(local_player.Character,velocity,reported or modules.CharacterMotion.GetVelocity(local_player.Character),applied_curve==nil and shot_curve(nil,charge)or applied_curve,charge)
    local ball=modules.Physics.NewState(origin,velocity,modules.Physics.BallRadius,now,spin)
    ball.LastKickerUserId=local_player.UserId
    return modules.Physics.GetFirstBoxEntry(ball,boundary,goal,now,6,false)
end

local function solve_shot(target,charge,is_throw,initial_aim,post_retry,reported)
    local character=local_player.Character
    if not character or not target then return nil end
    local goal = not is_throw and (state.LockedShotGoal or state.VolleyGoal or (state.FlickVolley and state.FlickGoal) or state.TargetGoal or goal_for(false)) or nil
    local mouth = goal and get_mouth(goal)
    if mouth then target = safe_shot_target(target, mouth) end
    local constants=is_throw and modules.Throw.Constants or nil
    charge=charge or modules.Shoot.GetChargeSecondsFromAlpha(1,character)
    local now=os.clock()
    local position=modules.CharacterMotion.GetPosition(character)
    local characterVelocity=modules.CharacterMotion.GetVelocity(character) or Vector3.zero
    if typeof(reported)~="Vector3"then
        local ok_rep,sanitized=pcall(modules.KickCore.SanitizeReportedVelocity,characterVelocity)
        reported=ok_rep and typeof(sanitized)=="Vector3"and sanitized or Vector3.zero
    end
    local curve_key=shot_curve(target,charge)
    local cached=state.ShotSolution
    if cached and cached.Goal==goal and cached.Character==character and cached.IsThrow==is_throw and cached.Curve==curve_key and now-cached.At<(mobile_device and .065 or .035)
        and math.abs(cached.Charge-charge)<.001 and(cached.Target-target).Magnitude<.02
        and position and(position-cached.Position).Magnitude<(mobile_device and .12 or .04)
        and(characterVelocity-cached.CharacterVelocity).Magnitude<(mobile_device and .25 or .1)then
        return table.clone(cached.Aim),cached.Velocity,cached.Origin,cached.Direction,cached.AppliedCurve
    end
    if not is_throw and goal and mouth then
        local pivot_aim,pivot_velocity,pivot_origin,pivot_direction,pivot_curve=pivot_solve(target,charge,initial_aim,goal,mouth)
        if pivot_aim then
            if config.ShotPreview and state.TargetGoal and now-(state.ShotPredictionAt or 0)>.12 then
                state.ShotPredictionAt=now
                state.ShotCrossing=predict_shot_crossing(pivot_origin,pivot_velocity,charge,state.TargetGoal,pivot_curve,reported)
            end
            if position then
                state.ShotSolution={Goal=goal,Character=character,IsThrow=false,Curve=curve_key,AppliedCurve=pivot_curve,At=now,Charge=charge,Target=target,Position=position,
                    CharacterVelocity=characterVelocity,Aim=table.clone(pivot_aim),Velocity=pivot_velocity,Origin=pivot_origin,Direction=pivot_direction}
            end
            return pivot_aim,pivot_velocity,pivot_origin,pivot_direction,pivot_curve
        end
    end
    local pass_type=is_throw and "Throw"or "Shot"
    local origin=launch_position(pass_type,initial_aim,charge)
    if not origin then return nil end
    local horizontal,vertical=modules.KickPowerups.GetVelocityMultipliers(modules.KickPowerups.GetMultiplier(character))
    local direction=flat(target-origin)
    if not direction then return nil end
    local airborne=type(initial_aim)=="table"and initial_aim.IsAirborne==true
    local aim={Origin=origin,Direction=direction,CameraCFrame=CFrame.lookAt(origin,origin+direction),IsAirborne=airborne}
    local inherited=modules.KickCore.GetInheritedVelocity(character,reported)
    inherited=direction*inherited:Dot(direction)
    local velocity
    for _=1,4 do
        local desired=raw_velocity(character,charge,nil,origin,horizontal,vertical,reported,constants,direction,target)
        if not desired or desired.Magnitude<.01 then return nil end
        local unscaled=Vector3.new(desired.X/horizontal,desired.Y/vertical,desired.Z/horizontal)-inherited
        if unscaled.Magnitude<.01 then return nil end
        aim.Direction=unscaled.Unit
        aim.Origin=origin
        aim.CameraCFrame=CFrame.lookAt(origin,origin+aim.Direction)
        local next_origin=launch_position(pass_type,aim,charge)or origin
        if(next_origin-origin).Magnitude<.01 then origin=next_origin break end
        origin=next_origin
    end
    aim.Origin=origin
    aim.CameraCFrame=CFrame.lookAt(origin,origin+aim.Direction)
    for _=1,4 do
        velocity=raw_velocity(character,charge,aim,origin,horizontal,vertical,reported,constants,direction,target)
        local desired=raw_velocity(character,charge,nil,origin,horizontal,vertical,reported,constants,direction,target)
        if not velocity or not desired then return nil end
        local desiredFlat=Vector3.new(desired.X,0,desired.Z)
        local actualFlat=Vector3.new(velocity.X,0,velocity.Z)
        local yawError=math.atan2(desired.Z,desired.X)-math.atan2(velocity.Z,velocity.X)
        yawError=(yawError+math.pi)%(2*math.pi)-math.pi
        local pitchError=math.atan2(desired.Y,desiredFlat.Magnitude)-math.atan2(velocity.Y,actualFlat.Magnitude)
        if math.abs(yawError)+math.abs(pitchError)<.0005 then break end
        local yaw=math.atan2(aim.Direction.Z,aim.Direction.X)+math.clamp(yawError,-.2,.2)
        local pitch=math.asin(math.clamp(aim.Direction.Y,-1,1))+math.clamp(pitchError,-.15,.15)
        aim.Direction=Vector3.new(math.cos(yaw)*math.cos(pitch),math.sin(pitch),math.sin(yaw)*math.cos(pitch))
        aim.CameraCFrame=CFrame.lookAt(origin,origin+aim.Direction)
    end
    velocity=raw_velocity(character,charge,aim,origin,horizontal,vertical,reported,constants,direction,target,nil,nil,not is_throw and curve_key or nil)
    if mouth and (target - origin).Magnitude <= 400 then
        local _, boundary = modules.Renderer.GetAuthoritativeMovementState()
        local lobby = workspace:FindFirstChild("Lobby")
        if goal and lobby and goal:IsDescendantOf(lobby) then boundary = modules.PracticeBoundary.GetIfReady() or boundary end
        if boundary then
            local flight_world = table.clone(boundary)
            flight_world.Solids = {}
            flight_world.GroundSolids = {}
            local curve = curve_key
            local function evaluate(yaw, pitch)
                local ray = table.clone(aim)
                ray.Direction = Vector3.new(math.cos(yaw) * math.cos(pitch), math.sin(pitch), math.sin(yaw) * math.cos(pitch))
                ray.CameraCFrame = CFrame.lookAt(origin, origin + ray.Direction)
                local start = launch_position(pass_type, ray, charge) or origin
                ray.Origin = start
                ray.CameraCFrame = CFrame.lookAt(start, start + ray.Direction)
                local kick_direction = flat(ray.Direction) or direction
                local speed = raw_velocity(character, charge, ray, start, horizontal, vertical, reported, constants, kick_direction, target, nil, nil, curve)
                if not speed then return nil end
                local normal_speed = speed:Dot(mouth.Forward)
                if math.abs(normal_speed) < .01 then return nil end
                local time = (mouth.PlanePosition - start):Dot(mouth.Forward) / normal_speed
                if time <= 0 or time > 6 then return nil end
                local spin = raw_spin(character, speed, reported, curve, charge)
                local ball = modules.Physics.NewState(start, speed, modules.Physics.BallRadius, 0, spin)
                ball.LastKickerUserId = local_player.UserId
                local sample
                for _ = 1, 7 do
                    sample = modules.Physics.GetStateAtTime(ball, time, flight_world)
                    local depth = (sample.Position - mouth.PlanePosition):Dot(mouth.Forward)
                    if math.abs(depth) < .01 then break end
                    local rate = sample.Velocity:Dot(mouth.Forward)
                    if math.abs(rate) < .01 then return nil end
                    time -= depth / rate
                    if time <= 0 or time > 6 then return nil end
                end
                if not sample or math.abs((sample.Position - mouth.PlanePosition):Dot(mouth.Forward)) > .1 then return nil end
                local error_x = (sample.Position - target):Dot(mouth.Lateral)
                local error_y = sample.Position.Y - target.Y
                return {Direction=kick_direction,Aim=ray, Velocity=speed, Origin=start, X=error_x, Y=error_y,
                    Loss=error_x*error_x+error_y*error_y,Time=time,Ball=ball,Crossing=sample.Position}
            end
            local yaw = math.atan2(aim.Direction.Z, aim.Direction.X)
            local pitch = math.asin(math.clamp(aim.Direction.Y, -1, 1))
            local best
            local safeWidth=math.max(0,mouth.HalfWidth-modules.Physics.BallRadius-.5)
            local safeBottom=mouth.BottomY+modules.Physics.BallRadius+.5
            local safeTop=mouth.TopY-modules.Physics.BallRadius-.5
            local function inside(sample)
                return sample and math.abs((sample.Crossing-mouth.PlanePosition):Dot(mouth.Lateral))<=safeWidth
                    and sample.Crossing.Y>=safeBottom and sample.Crossing.Y<=safeTop
            end
            for _ = 1, 9 do
                local sample = evaluate(yaw, pitch)
                if not sample then break end
                if inside(sample) and (not best or sample.Loss < best.Loss) then best = sample end
                if inside(sample) and sample.Loss < .0225 then break end
                local dx = evaluate(yaw + .01, pitch)
                local dy = evaluate(yaw, pitch + .01)
                if not dx or not dy then break end
                local xx, yx = (dx.X-sample.X)/.01, (dx.Y-sample.Y)/.01
                local xy, yy = (dy.X-sample.X)/.01, (dy.Y-sample.Y)/.01
                local determinant = xx*yy-xy*yx
                if math.abs(determinant) < .001 then break end
                yaw -= math.clamp((sample.X*yy-sample.Y*xy)/determinant, -.15, .15)
                pitch = math.clamp(pitch-math.clamp((sample.Y*xx-sample.X*yx)/determinant, -.12, .12), -.4, 1.2)
            end
            if not best then
                for _,yawOffset in ipairs({0,-.02,.02,-.05,.05,-.1,.1})do
                    for _,pitchOffset in ipairs({0,-.03,.03,-.07,.07})do
                        local sample=evaluate(yaw+yawOffset,pitch+pitchOffset)
                        if inside(sample) and (not best or sample.Loss<best.Loss)then best=sample end
                    end
                end
            end
            if best and not post_retry then
                local ok,actual=pcall(modules.Physics.GetStateAtTime,best.Ball,best.Time,boundary)
                local safeWidth=math.max(0,mouth.HalfWidth-shot_clearance()+.5)
                local blocked=ok and actual and (actual.Position-best.Crossing).Magnitude>1.5
                local outside=math.abs((best.Crossing-mouth.PlanePosition):Dot(mouth.Lateral))>safeWidth
                    or best.Crossing.Y<mouth.BottomY+modules.Physics.BallRadius+1
                    or best.Crossing.Y>mouth.TopY-modules.Physics.BallRadius-1
                if blocked or outside or best.Loss>2.25 then
                    local position=mouth.PlanePosition+mouth.Lateral*math.clamp((target-mouth.PlanePosition):Dot(mouth.Lateral),-safeWidth*.7,safeWidth*.7)
                    local fallback=Vector3.new(position.X,math.clamp(target.Y,mouth.BottomY+shot_clearance(),mouth.TopY-shot_clearance()),position.Z)
                    if (fallback-target).Magnitude>.1 then
                        return solve_shot(fallback,charge,is_throw,initial_aim,true,reported)
                    end
                    return nil
                end
            end
            if best then
                aim, velocity, origin, direction = best.Aim, best.Velocity, best.Origin, best.Direction
            else
                return nil
            end
        end
    end
    if config.ShotPreview and not is_throw and state.TargetGoal and now-(state.ShotPredictionAt or 0)>.12 then
        state.ShotPredictionAt=now
        local crossing=predict_shot_crossing(origin,velocity,charge,state.TargetGoal,curve_key,reported)
        state.ShotCrossing=crossing
    end
    if position then
        state.ShotSolution={Goal=goal,Character=character,IsThrow=is_throw,Curve=curve_key,At=now,Charge=charge,Target=target,Position=position,
            CharacterVelocity=characterVelocity,Aim=table.clone(aim),Velocity=velocity,Origin=origin,Direction=direction,AppliedCurve=curve_key}
    end
    return aim,velocity,origin,direction,curve_key
end

local function keeper_save_miss(ball,boundary,keeper,entry,entered_at,now)
    local dive=modules.Dive
    local assist=modules.DiveAssist
    local physics=modules.Physics
    local root=keeper.Root
    local flight=math.max(0,entered_at-now)
    local predicted=root.CFrame+root.AssemblyLinearVelocity*math.min(flight,.25)
    local keeper_root={CFrame=predicted,Position=predicted.Position}
    local active=dive.GetMotionSample and dive.GetMotionSample(root)
    if active then
        local remaining=math.max(0,dive.Constants.SaveWindowSeconds-active.ElapsedSeconds)
        if flight<=remaining+.08 then
            local best=math.huge
            local previous=ball
            for i=1,12 do
                local t=flight*i/12
                local sample=physics.GetStateAtTime(previous,now+t,boundary)
                previous=sample
                local frame=root.CFrame+dive.GetMotionOffset(active,t)
                local miss=modules.Hitboxes.GetMissVector(frame*modules.Hitboxes.AirReceive.CFrameOffset,
                    modules.Hitboxes.AirReceive,sample.Position)
                if typeof(miss)=="Vector3"then best=math.min(best,miss.Magnitude)end
            end
            return best
        end
    end
    local lateral=entry-predicted.Position
    local movement=root.AssemblyLinearVelocity
    local reverse=movement:Dot(lateral)<0 and math.min(.12,movement.Magnitude*.006)or 0
    local reaction=.12+reverse
    if active then reaction=math.max(reaction,dive.Constants.MovementRestoreStartsAtSeconds-active.ElapsedSeconds)end
    local launch_at=math.max(now+reaction,entered_at-(dive.Constants.HitboxCurveSeconds or .6))
    if launch_at>=entered_at then return (entry-predicted.Position).Magnitude end
    local ok_live,live=pcall(physics.GetStateAtTime,ball,launch_at,boundary)
    if not ok_live or type(live)~="table" then return nil end
    local best=math.huge
    local standing={CanExtendReach=false,ElapsedSeconds=0,WarpedSeconds=0,TravelScale=1,Distance=0,GetVerticalOffset=function()return 0 end}
    local ok_still,still=pcall(assist.FindFlightIntercept,ball,boundary,predicted,predicted.LookVector,now,standing)
    if ok_still and type(still)=="table" and type(still.MissDistance)=="number" and type(still.OffsetSeconds)=="number" and now+still.OffsetSeconds<entered_at then
        best=still.MissDistance
    end
    for _,name in ipairs({"F","LF","L","LB","B","RB","R","RF"})do
        local ok_choice,choice=pcall(dive.GetDirectionChoiceByName,name)
        local ok_direction,direction=ok_choice and pcall(dive.GetWorldDirection,choice,predicted,predicted.LookVector)
        if ok_direction and typeof(direction)=="Vector3" then
            local ok_assist,info=pcall(assist.GetAssist,live,boundary,keeper_root,direction,launch_at)
            local aimed=direction
            local context={CanExtendReach=true,ElapsedSeconds=0,WarpedSeconds=0,TravelScale=1,Distance=dive.GetDistance(keeper.Character),GetVerticalOffset=dive.GetVerticalTravel}
            if ok_assist and type(info)=="table" then
                if type(info.YawRadians)=="number" and info.YawRadians~=0 then
                    local ok_rotate,rotated=pcall(dive.RotateFlatDirection,direction,info.YawRadians)
                    if ok_rotate and typeof(rotated)=="Vector3" then aimed=rotated end
                end
                local up=info.InitialVerticalVelocity or dive.Constants.InitialVerticalVelocity
                local gravity=info.Gravity or dive.Constants.GravityStudsPerSecondSquared
                context={CanExtendReach=false,ElapsedSeconds=0,WarpedSeconds=0,TravelScale=info.TravelScale or 1,Distance=dive.GetDistance(keeper.Character)+(info.ExtraDistance or 0),GetVerticalOffset=function(t)return up*t+.5*gravity*t*t end}
            end
            local ok_hit,hit=pcall(assist.FindFlightIntercept,live,boundary,predicted,aimed,launch_at,context,live)
            if ok_hit and type(hit)=="table" and type(hit.MissDistance)=="number" and type(hit.OffsetSeconds)=="number" and hit.OffsetSeconds<entered_at-launch_at then
                best=math.min(best,hit.MissDistance)
            end
        end
    end
    return best
end

local function choose_shot(target,goal)
    if not target or not goal or config.ShotPlacement~="Auto" or not shot_redirect_enabled() then return target end
    if is_goalkeeper()or not(owns_ball()or modules.ClientShoot.IsCharging()or state.AutoShot or state.FlickVolley or state.VolleyTarget)then return target end
    local keeper,nearest
    local team=select(2,goal_for(false))
    for _,actor in ipairs(state.Actors)do
        if actor.Keeper and actor.Root.Parent and(actor.Team==team or team=="Practice")then
            local distance=(actor.Root.Position-goal.Position).Magnitude
            if not nearest or distance<nearest then keeper,nearest=actor,distance end
        end
    end
    if not keeper then return target end
    local now_clock=os.clock()
    if state.ShotSearchAt and now_clock-state.ShotSearchAt<(mobile_device and .45 or .2) and state.ShotSearchGoal==goal
        and state.ShotSearchKeeper and (keeper.Root.Position-state.ShotSearchKeeper).Magnitude<.75
        and state.ShotSearchOrigin and(local_root().Position-state.ShotSearchOrigin).Magnitude<.75
        and state.ShotSearchVelocity and(keeper.Root.AssemblyLinearVelocity-state.ShotSearchVelocity).Magnitude<2
        and state.ShotSearchDiving==modules.Dive.IsDiveConstraintActive(keeper.Root)then
        return state.ShotSearchTarget or target
    end
    local _,boundary=modules.Renderer.GetAuthoritativeMovementState()
    local mouth=get_mouth(goal)
    if not boundary or not mouth then return target end
    local candidates=state.ShotCandidates
    if not candidates then return target end
    local charge=modules.Shoot.GetChargeSecondsFromAlpha(1,local_player.Character)
    local old_solution,old_crossing,old_prediction,old_goal=state.ShotSolution,state.ShotCrossing,state.ShotPredictionAt,state.TargetGoal
    state.TargetGoal=goal
    local best,best_miss=target,-math.huge
    local started=os.clock()
    for index=1,#candidates do
        if index>(mobile_device and 3 or 6)and best_miss>-math.huge then break end
        if os.clock()-started>(mobile_device and .005 or .012)then break end
        local candidate=candidates[index].Target
        state.ShotProbeTarget=candidate
        state.ShotSolution=nil
        local ray,velocity,origin,_,applied_curve=solve_shot(candidate,charge,false,nil)
        if ray and velocity and origin then
            local now=modules.Clock.GetSmoothedServerTime()
            local spin=raw_spin(local_player.Character,velocity,nil,applied_curve,charge)
            local ball=modules.Physics.NewState(origin,velocity,modules.Physics.BallRadius,now,spin)
            ball.LastKickerUserId=local_player.UserId
            local ok,entry,entered_at=pcall(modules.Physics.GetFirstBoxEntry,ball,boundary,goal,now,4,false)
            if ok and typeof(entry)=="Vector3" and type(entered_at)=="number" then
                local blocked=false
                local previous=origin
                for sample=1,8 do
                    local elapsed=(entered_at-now)*sample/8
                    local ok_state,flight=pcall(modules.Physics.GetStateAtTime,ball,now+elapsed,boundary)
                    if not ok_state or not flight or typeof(flight.Position)~="Vector3"then blocked=true break end
                    for _,actor in ipairs(state.Actors)do
                        if actor~=keeper and not actor.Friendly and actor.Root.Parent and not actor.Character:GetAttribute("Ragdolled")then
                            local frame={CFrame=actor.Root.CFrame}
                            local drift=actor.Root.AssemblyLinearVelocity*math.min(elapsed,.3)
                            local ok_hit,hit=pcall(modules.Hitboxes.GetSegmentEnterAlpha,frame,modules.Hitboxes.Receive,previous-drift,flight.Position-drift)
                            if ok_hit and hit~=nil then blocked=true break end
                        end
                    end
                    if blocked then break end
                    previous=flight.Position
                end
                if not blocked then
                    local miss=keeper_save_miss(ball,boundary,keeper,entry,entered_at,now)
                    if miss and miss>best_miss then best,best_miss=candidate,miss end
                end
            end
        end
    end
    state.ShotProbeTarget=nil
    state.ShotSolution,state.ShotCrossing,state.ShotPredictionAt,state.TargetGoal=old_solution,old_crossing,old_prediction,old_goal
    state.ShotSearchAt=now_clock
    state.ShotSearchGoal=goal
    state.ShotSearchKeeper=keeper.Root.Position
    state.ShotSearchOrigin=local_root().Position
    state.ShotSearchVelocity=keeper.Root.AssemblyLinearVelocity
    state.ShotSearchDiving=modules.Dive.IsDiveConstraintActive(keeper.Root)
    state.ShotSearchTarget=best
    return best
end

local function feint_aim(original)
    if state.PrivateEditor and state.PrivateEditor.Enabled then return nil end
    if spinShot and state.SpinPreviewComputing then
        local sweep=spinShot.PreviewAim(original)
        if sweep then return sweep end
    end
    if state.SpinShotArmed or state.SpinShotActive then return nil end
    if not config.FeintShot or not state.FeintActive or state.FeintCommitted or not state.FeintPath then return nil end
    local target=state.FeintRealTarget or state.ShotTarget
    if not target then return nil end
    local style=state.ActiveFeintMode or config.FeintMode
    if style=="Semi Legit"or style=="Wall Flick"or style=="Pass Feint"then
        return feintStyles and feintStyles.Aim(original)or nil
    end
    if style=="Blatant"then
        local goal=state.TargetGoal or goal_for(false)
        local mouth=goal and get_mouth(goal)
        if not mouth then return nil end
        if not state.FeintBlatantAim then
            local real=safe_shot_target(target,mouth)
            local lateral=(real-mouth.PlanePosition):Dot(mouth.Lateral)
            local side=lateral>=0 and -1 or 1
            local width=math.max(0,mouth.HalfWidth-shot_clearance())
            local position=mouth.PlanePosition+mouth.Lateral*side*math.max(width*.7,math.abs(lateral)*.7)
            local fake=safe_shot_target(Vector3.new(position.X,real.Y,position.Z),mouth)
            local aim=solve_shot(fake,nil,false,original)
            if not aim then return nil end
            state.FeintBlatantAim=table.clone(aim)
        end
        return table.clone(state.FeintBlatantAim)
    end
    if not state.FeintBaseAim then
        local aim=solve_shot(target,nil,false,original)
        if not aim then return nil end
        state.FeintBaseAim=table.clone(aim) state.FeintBaseTarget=target
    end
    local path=state.FeintPath
    local progress=math.clamp((os.clock()-(state.FeintStartedAt or 0))/(state.FeintDuration or .25),0,1)
    local a,b=path[1],path[#path]
    for i=2,#path do if progress<=path[i].At then a,b=path[i-1],path[i]break end end
    local alpha=math.clamp((progress-a.At)/math.max(.001,b.At-a.At),0,1)
    alpha=alpha*alpha*(3-2*alpha)
    local offset=a.Offset:Lerp(b.Offset,alpha)
    if progress>=1 then offset=Vector2.zero end
    local aim=state.FeintBaseAim
    local frame=CFrame.lookAt(Vector3.zero,aim.Direction)*CFrame.Angles(math.rad(offset.Y*14),math.rad(offset.X*24),0)
    local direction=frame.LookVector
    return {Origin=aim.Origin,Direction=direction,CameraCFrame=CFrame.lookAt(aim.Origin,aim.Origin+direction),IsAirborne=aim.IsAirborne}
end

local function aim_payload(original)
    if state.PrivateEditor then local custom=state.PrivateEditor.Aim(original)if custom then return custom end end
    if not state.Alive or not can_act() then return original end
    if state.AutoKickTarget then
        local target=state.AutoKickTarget
        local origin=original and original.Origin or workspace.CurrentCamera.CFrame.Position
        if(target-origin).Magnitude>.01 then
            local result=table.clone(original or {})
            result.Origin=origin result.Direction=(target-origin).Unit
            result.CameraCFrame=CFrame.lookAt(origin,target)
            result.TargetPosition=target result.ClientHit=nil
            return result
        end
        return original
    end
    if not is_goalkeeper()and not state.MagnetSteal and(owns_ball()or modules.ClientShoot.IsCharging())then
        local fake=feint_aim(original)
        if fake then return fake end
    end
    if spinShot and(state.SpinShotActive or state.SpinShotArmed)then original=spinShot.Aim(original)end
    if state.MagnetSteal then
        local target=state.MagnetStealTarget or modules.Renderer.GetPosition()
        local origin=original and original.Origin or workspace.CurrentCamera.CFrame.Position
        if target and (target-origin).Magnitude>.01 then
            local result=table.clone(original or {})
            result.Origin=origin result.Direction=(target-origin).Unit
            result.CameraCFrame=CFrame.lookAt(origin,target)
            result.TargetPosition=target result.ClientHit=nil
            return result
        end
        return original
    end
    if modules.ItemUse.IsEquipped() then
        if config.ItemAimbot and state.ItemTarget and state.ItemTarget.Root.Parent then
            local target = state.ItemTarget.Root.Position
            local origin = original and original.Origin or workspace.CurrentCamera.CFrame.Position
            local result = table.clone(original or {})
            result.Origin = origin
            result.Direction = (target - origin).Unit
            result.CameraCFrame = CFrame.lookAt(origin, target)
            result.ClientHit = nil
            result.TargetPosition = target
            return result
        end
        return original
    end
    if config.AutoPass and state.PassTarget and state.PassTarget.Root.Parent then
        local target = state.PassPoint or state.PassTarget.Root.Position + state.PassTarget.Root.AssemblyLinearVelocity * 0.15
        local origin = original and original.Origin or workspace.CurrentCamera.CFrame.Position
        local result = table.clone(original or {})
        result.Origin = origin
        result.Direction = (target - origin).Unit
        result.CameraCFrame = CFrame.lookAt(origin, target)
        result.TargetPosition = target
        result.ClientHit = nil
        return result
    end
    if is_goalkeeper()then
        if config.KeeperClearAimbot and modules.Keeper.IsForcedClearActive()then
            local teammate=best_teammate()
            if teammate then
                local result=table.clone(original or {})
                local origin=result.Origin or workspace.CurrentCamera.CFrame.Position
                local lead=math.clamp((teammate.Root.Position-origin).Magnitude/95,.12,.55)
                local target=teammate.Root.Position+teammate.Root.AssemblyLinearVelocity*lead
                if(target-origin).Magnitude>.01 then
                    result.Origin=origin result.Direction=(target-origin).Unit
                    result.CameraCFrame=CFrame.lookAt(origin,target)
                    result.TargetPosition=target result.ClientHit=nil
                    return result
                end
            end
        end
        return original
    end
    if (shot_redirect_enabled() or config.CurveShot or config.UnsavableShot or state.FlickVolley or state.VolleyTarget or(state.PrivateEditor and state.PrivateEditor.Enabled)or (config.FeintShot and state.FeintActive)) and shot_target() and not modules.Pass.IsCharging() and not is_goalkeeper()
        and(owns_ball()or modules.ClientShoot.IsCharging()or state.AutoShot or state.FlickVolley or state.VolleyTarget)then
        local charge=modules.ClientShoot.IsCharging()and modules.Shoot.GetChargeSecondsFromAlpha(modules.ClientShoot.GetFullChargeProgress()or 1,local_player.Character)or nil
        return solve_shot(shot_target(), charge, false, original) or original
    end
    return original
end

local function rewrite_command(command)
    if type(command) ~= "table" then return end
    if state.MagnetSteal then return end
    if command.PassType=="Shot" and type(command.Curve)=="number" then state.NativeCurve=command.Curve end
    if config.AutoPass and state.PassInput and state.PassTarget and type(state.PassTarget.UserId)=="number"and state.PassTarget.Root.Parent
        and (command.PassType=="FreeLowPass"or command.PassType=="AssistedPass")then
        local target=state.PassPoint or state.PassTarget.Root.Position
        local origin=typeof(command.ClientPosition)=="Vector3"and command.ClientPosition or modules.Renderer.GetPosition()
        if typeof(origin)=="Vector3"and typeof(target)=="Vector3"and (target-origin).Magnitude>1 then
            if state.PassLob then
                local direction=flat(target-origin)
                local eye=type(command.AimDirection)=="table"and typeof(command.AimDirection.Origin)=="Vector3"
                    and command.AimDirection.Origin or origin
                command.PassType="FreeLobPass"
                command.AimDirection={Origin=eye,Direction=direction,
                    CameraCFrame=CFrame.lookAt(eye,eye+direction),TargetPosition=target}
                command.KickDirection=direction
                command.TargetPosition=target
                command.TargetUserId=nil
                command.TargetData=nil
                return
            end
            local reported=typeof(command.PlayerVelocity)=="Vector3"and command.PlayerVelocity or Vector3.zero
            local ok,velocity,charge,aim=pcall(modules.AssistedPass.GetVelocityToTarget,local_player.Character,origin,target,reported,command.ChargeSeconds)
            if ok and typeof(velocity)=="Vector3"and type(charge)=="number"then
                local direction=typeof(aim)=="Vector3"and aim or (target-origin).Unit
                local eye=type(command.AimDirection)=="table"and typeof(command.AimDirection.Origin)=="Vector3"and command.AimDirection.Origin or origin
                command.AimDirection={Origin=eye,Direction=direction,CameraCFrame=CFrame.lookAt(eye,eye+direction),IsAirborne=false,TargetPosition=target}
                command.KickDirection=flat(target-origin)
                command.ChargeSeconds=charge
                command.PassType="AssistedPass"
                command.TargetUserId=state.PassTarget.UserId
                command.TargetPosition=target
                command.TargetData={TargetUserId=state.PassTarget.UserId,IsGuaranteedClosePass=false}
            end
        end
    end
    if not is_goalkeeper()and command.PassType=="Shot"then
        local fake=(spinShot and spinShot.PreviewAim(command.AimDirection))or feint_aim(command.AimDirection)
        if fake then
            command.AimDirection=fake command.KickDirection=flat(fake.Direction)
            command.TargetPosition=nil command.Curve=0
            return
        end
    end
    if not is_goalkeeper()and command.PassType=="Shot"and config.CurveShot then command.Curve=0 end
    if not is_goalkeeper()and command.PassType == "Shot" and (shot_redirect_enabled() or config.CurveShot or config.UnsavableShot or state.FlickVolley or state.VolleyTarget or(state.PrivateEditor and state.PrivateEditor.Enabled)or (config.FeintShot and state.FeintActive)) and shot_target() then
        local reported=typeof(command.PlayerVelocity)=="Vector3"and command.PlayerVelocity or nil
        local ray, solved_velocity, _, direction, applied_curve = solve_shot(shot_target(), command.ChargeSeconds, false, command.AimDirection, nil, reported)
        if ray then
            command.AimDirection = ray
            command.KickDirection = direction
            command.TargetPosition = nil
            command.Curve = applied_curve
            state.CommittedShotCurve=applied_curve
            state.CommittedShotVelocity=solved_velocity
            state.CommittedShotCharge=command.ChargeSeconds
            state.CommittedShotAt=os.clock()
        end
    end
end

local lateCancel=(function()
    local controller={}
    local pending,generation,lastFrame=nil,0,1/60
    local nativeBegin,nativeEnd
    local possessionCharacter,hadBall,feinted=nil,false,false
    function controller.Bind(beginInput,endInput)
        nativeBegin=beginInput or nativeBegin
        nativeEnd=endInput or nativeEnd
    end
    function controller.Clear(cancel)
        local had=pending~=nil
        pending=nil state.LateCancelPending=false
        if cancel and had and modules.ClientShoot.IsCharging()then modules.ClientShoot.CancelCharge()end
    end
    function controller.BeginShot()
        generation+=1
        controller.Clear(false)
    end
    function controller.Pending()
        return pending~=nil
    end
    function controller.Queue(input,processed)
        if processed or state.AutomaticDribble or state.LateCancelExecuting or not config.LateShotCancel or is_goalkeeper()or not owns_ball()
            or feinted or not modules.ClientShoot.IsCharging()
            or(input and not modules.Controls.IsInput("Dribble",input))or not can_act()
            or(config.LateCancelMode~="Blatant"and(modules.Dodge.IsDribbling()or modules.Controls.IsOnCooldown("Dribble")))then return false end
        if pending then return true end
        local character=local_player.Character
        local progress=math.clamp(modules.ClientShoot.GetFullChargeProgress()or 0,0,1)
        local constants=modules.KickCore.Constants
        local margin=math.max(math.clamp(config.LateCancelMargin or 30,10,100)/1000,math.min(lastFrame,.05))
        local remaining=math.max(0,constants.MaximumChargeSeconds*(1-progress)+(constants.FullChargeGraceSeconds or 0)-margin)
        if state.FeintActive and state.FeintHoldUntil then remaining=math.max(remaining,state.FeintHoldUntil-os.clock()-margin)end
        pending={Input=input,Character=character,Generation=generation,Deadline=os.clock()+remaining,Mode=config.LateCancelMode}
        state.LateCancelPending=true
        return true
    end
    function controller.AutoQueue()
        local hasBall=owns_ball()
        if possessionCharacter~=local_player.Character or not hasBall then
            controller.Clear(false)
            possessionCharacter=local_player.Character
            feinted=false
        elseif not hadBall then
            feinted=false
        end
        hadBall=hasBall
        if pending then return true end
        if not hasBall or feinted or not state.Alive then return false end
        if config.LateCancelMode=="Blatant"then return controller.Queue(nil,false)end
        local input=modules.Controls.CreateInput("Dribble")
        return input and controller.Queue(input,false)or false
    end
    function controller.EndDribble(input)
        if not state.LateCancelExecuting and pending and pending.Mode~="Blatant"and(pending.Input==input or modules.Controls.IsInput("Dribble",input))then return true end
        return false
    end
    function controller.Step(dt)
        lastFrame=math.clamp(dt or lastFrame,1/240,.1)
        controller.AutoQueue()
        local queued=pending
        if not queued then return end
        if not state.Alive or not config.LateShotCancel or local_player.Character~=queued.Character
            or queued.Generation~=generation or is_goalkeeper()or not owns_ball()
            or not modules.ClientShoot.IsCharging()then controller.Clear(false)return end
        if not can_act()then controller.Clear(true)return end
        if os.clock()<queued.Deadline then return end
        state.LateCancelExecuting=true
        local ok,started
        if queued.Mode=="Blatant"then
            ok,started=pcall(function()
                modules.ClientShoot.CancelCharge()
                return not modules.ClientShoot.IsCharging()
            end)
        else
            ok,started=pcall(dribble_tap)
        end
        state.LateCancelExecuting=false
        if not ok then state.Errors["late shot cancel"]=tostring(started)return end
        if not started then return end
        feinted=true
        pending=nil state.LateCancelPending=false
        state.ShotInput=nil state.FullChargeAt=nil state.AutoShot=false
        state.FeintActive=false state.FeintCommitted=false
        state.CancelShotUntil=os.clock()+.6
        state.Errors["late shot cancel"]=nil
    end
    return controller
end)()


local silent_keeper_dive
local likely_redirect_receiver
local keeper_charge_crossing
local function install_hooks()
    patch(modules.Keeper,"Dive",function(original)
        return function(...)
            if config.AutoGoalkeeper and config.KeeperMode=="Silent"and silent_keeper_dive then
                return silent_keeper_dive(original,...)
            end
            return original(...)
        end
    end)
    patch(modules.ClientShoot,"HandleInputEnded",function(original)
        return function(...)
            local previous=state.ShotReleaseThread
            state.ShotReleaseThread=coroutine.running()
            local results=table.pack(pcall(original,...))
            state.ShotReleaseThread=previous
            if not results[1]then error(results[2],0)end
            return table.unpack(results,2,results.n)
        end
    end)
    if spinShot then spinShot.AttachPreview(patch)end
    local chargeContext
    if debug.getupvalues then
        local ok,values=pcall(debug.getupvalues,modules.ClientShoot.UpdateChargePath)
        if ok then
            for _,value in values do
                if type(value)=="table"and type(value.GetChargeVelocity)=="function"and type(value.GetChargeAimRay)=="function"then chargeContext=value break end
            end
        end
    end
    if chargeContext then
        patch(chargeContext,"StartCharge",function(original)
            return function(allow,maximum,bicycle,finish,input,headbutt,...)
                state.FeintPrepared=nil state.FeintReleaseInput=nil state.FeintHoldUntil=nil
                if config.FeintShot and not config.SpinShot and not state.FlickTechShot and not state.AutoKickStarting
                    and not bicycle and not headbutt and not state.MagnetSteal and not state.FlickVolley
                    and not is_goalkeeper()and owns_ball()and within_shoot_range()then
                    state.FeintPrepared=not config.SpinShot and feint_random:NextNumber()<math.clamp(config.FeintChance,0,100)/100
                    if state.FeintPrepared and feintStyles and not feintStyles.Prepare()then state.FeintPrepared=false end
                    if state.FeintPrepared and config.FeintDelay then
                        maximum=math.max(maximum or 0,math.clamp(tonumber(config.FeintTime)or 1,.6,1.6)+
                            (modules.KickCore.Constants.AimLockSeconds or .1)+.08)
                    end
                end
                local result=table.pack(original(allow,maximum,bicycle,finish,input,headbutt,...))
                if not result[1]then state.FeintPrepared=nil state.FeintHoldUntil=nil end
                return table.unpack(result,1,result.n)
            end
        end)
        patch(chargeContext,"GetChargeAimRay",function(original)
            return function(...)
                local ray=original(...)
                return feint_aim(ray)or ray
            end
        end)
        patch(chargeContext,"GetChargeVelocity",function(original)
            return function(origin,power,...)
                if typeof(origin)=="Vector3"and not is_goalkeeper()then
                    local fake=feint_aim(chargeContext.GetChargeAimRay())
                    if fake then
                        local character=local_player.Character
                        local seconds=chargeContext.GetChargeSecondsFromPower(power or chargeContext.GetCurrentPower())
                        local h,v=modules.KickPowerups.GetVelocityMultipliers(modules.KickPowerups.GetMultiplier(character))
                        local velocity=raw_velocity(character,seconds,fake,origin,h,v,chargeContext.GetReportedVelocity(),nil,
                            flat(fake.Direction),nil,shot_boundary(),nil,0)
                        if velocity then return velocity,fake end
                    end
                end
                return original(origin,power,...)
            end
        end)
    else
        state.Errors["feint controller"]="Native charge controller unavailable"
    end
    patch(modules.GoalEffects,"Play",function(original)
        return function(name,position,goal_part)
            if config.GoalEffectChanger and config.GoalEffect~="Default" then
                local ball_state=modules.Renderer.GetAuthoritativeMovementState()
                local lastKicker=ball_state and ball_state.LastKickerUserId
                if lastKicker==local_player.UserId or os.clock()-(state.LastShotAt or -math.huge)<18 then
                    name=config.GoalEffect
                end
            end
            return original(name,position,goal_part)
        end
    end)
    patch(modules.Renderer,"SetSkin",function(original)
        return function(ball_id,skin_name,...)
            if config.BallChanger and config.BallSkin~="Default"and ball_id==state.SkinBallId and not state.RestoringBallSkin then
                skin_name=config.BallSkin
            end
            return original(ball_id,skin_name,...)
        end
    end)
    patch(modules.KickCore,"GetLaunchMultiplier",function(original)
        return function(kind,character)
            local multiplier=original(kind,character)
            if character==local_player.Character and kind==modules.KickCore.LaunchKinds.Kick
                and shot_boost_active() then
                return multiplier*math.clamp(config.ShotBoostMultiplier,1,1.5)
            end
            return multiplier
        end
    end)
    local function remember_curve(character,args,velocity)
        if character~=local_player.Character or typeof(velocity)~="Vector3"then return velocity end
        local assisted=shot_redirect_enabled()or config.CurveShot or config.FeintShot or config.SpinShot
            or state.FlickVolley or state.VolleyTarget or(state.PrivateEditor and state.PrivateEditor.Enabled)
        local preview=state.SpinPreviewComputing or(config.FeintShot and state.FeintActive and not state.FeintCommitted)
        if assisted and state.ShotReleaseThread==coroutine.running()and not preview and not state.MagnetSteal and not state.AutoKickTarget and not is_goalkeeper()and args[7]==nil then
            local goal=state.LockedShotGoal or state.VolleyGoal or state.TargetGoal or goal_for(false)
            local mouth=goal and get_mouth(goal)
            local origin=launch_position("Shot",args[2],args[1])
            local function safe(candidate,curve,from)
                if not mouth or not from then return false end
                local ok,crossing,arrival=pcall(predict_shot_crossing,from,candidate,args[1],goal,curve or 0,args[6])
                if not ok or typeof(crossing)~="Vector3"then return false end
                local margin=shot_clearance()+.3
                local inside=math.abs((crossing-mouth.PlanePosition):Dot(mouth.Lateral))<=math.max(0,mouth.HalfWidth-margin)
                    and crossing.Y>=mouth.BottomY+margin and crossing.Y<=mouth.TopY-margin-1
                if not inside then return false end
                local boundary=shot_boundary()
                local lobby=workspace:FindFirstChild("Lobby")
                if lobby and goal:IsDescendantOf(lobby)then boundary=modules.PracticeBoundary.GetIfReady()or boundary end
                if not boundary then return false end
                local serverNow=modules.Clock.GetSmoothedServerTime()
                local spin=raw_spin(local_player.Character,candidate,args[6],curve or 0,args[1])
                local flight=modules.Physics.NewState(from,candidate,modules.Physics.BallRadius,serverNow,spin)
                flight.LastKickerUserId=local_player.UserId
                if type(arrival)~="number"then return false end
                local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances={local_player.Character,workspace.CurrentCamera,goal.Parent}
                local ignored=params.FilterDescendantsInstances
                for _,actor in ipairs(state.Actors)do ignored[#ignored+1]=actor.Character end
                params.FilterDescendantsInstances=ignored
                params.RespectCanCollide=true
                local previous=from
                for i=1,6 do
                    local elapsed=math.max(0,arrival-serverNow-.03)*i/6
                    local sample=modules.Physics.GetStateAtTime(flight,serverNow+elapsed,boundary)
                    if not sample then return false end
                    local delta=sample.Position-previous
                    if delta.Magnitude>.001 and workspace:Raycast(previous,delta,params)then return false end
                    for _,actor in ipairs(state.Actors)do
                        if not actor.Keeper and actor.Root.Parent and not actor.Character:GetAttribute("Ragdolled")then
                            local drift=actor.Root.AssemblyLinearVelocity*math.min(elapsed,.25)
                            if modules.Hitboxes.GetSegmentEnterAlpha({CFrame=actor.Root.CFrame},modules.Hitboxes.Receive,previous-drift,sample.Position-drift)~=nil then return false end
                        end
                    end
                    previous=sample.Position
                end
                return true
            end
            if mouth and not safe(velocity,args[12],origin)then
                local target=state.PrivateEditor and state.PrivateEditor.Enabled and state.PrivateEditor.FinalTarget()
                    or shot_target()or mouth.PlanePosition
                local previous=state.SafeCurveOverride
                local recovered=false
                for attempt,curve in ipairs({(args[12]or 0)*.5,0,0})do
                    state.SafeCurveOverride=curve state.ShotSolution=nil
                    if attempt==3 then
                        target=Vector3.new(mouth.PlanePosition.X,mouth.BottomY+(mouth.TopY-mouth.BottomY)*.35,mouth.PlanePosition.Z)
                    end
                    local ok,aim,candidate,from,direction,applied=pcall(solve_shot,safe_shot_target(target,mouth),args[1],false,args[2],nil,args[6])
                    if ok and aim and candidate and safe(candidate,applied,from)then
                        args[2]=aim args[8]=direction args[9]=nil args[12]=applied args.n=math.max(args.n,12)
                        velocity=candidate recovered=true break
                    end
                end
                state.SafeCurveOverride=previous
                if not recovered then state.Errors["shot validation"]="No goal-bound solution for current shot"end
            end
        end
        local launches=state.LaunchCurves or {}
        state.LaunchCurves=launches
        launches[#launches+1]={Velocity=velocity,Charge=args[1],Curve=args[12],At=os.clock()}
        if #launches>12 then table.remove(launches,1)end
        return velocity
    end
    patch(modules.Shoot,"GetVelocity",function(original)
        return function(character,...)
            if character==local_player.Character and state.AutoKickTarget then return original(character,...)end
            local args=table.pack(...)
            if character==local_player.Character and not state.MagnetSteal and not is_goalkeeper()and args[7]==nil then
                local custom=state.PrivateEditor and state.PrivateEditor.Enabled and state.PrivateEditor.FinalTarget()
                local releasing=state.ShotReleaseThread==coroutine.running()
                local fake=custom and not releasing and state.PrivateEditor.Aim(args[2])or(not custom and feint_aim(args[2]))
                if fake then
                    args[2]=fake args[8]=flat(fake.Direction)args[9]=nil args[12]=0 args.n=math.max(args.n,12)
                elseif custom or shot_redirect_enabled()or config.CurveShot or config.UnsavableShot or state.FlickVolley or state.VolleyTarget
                    or(config.FeintShot and state.FeintActive and state.FeintCommitted)then
                    local aim,_,_,direction,curve=solve_shot(custom or shot_target(),args[1],false,args[2],nil,args[6])
                    if aim then
                        args[2]=aim args[8]=direction args[9]=nil args[12]=curve args.n=math.max(args.n,12)
                    elseif config.CurveShot then
                        args[12]=0 args.n=math.max(args.n,12)
                    end
                end
            end
            return remember_curve(character,args,original(character,table.unpack(args,1,args.n)))
        end
    end)
    patch(modules.Shoot,"GetSpin",function(original)
        return function(character,velocity,movement,curve,charge)
            if character==local_player.Character and typeof(velocity)=="Vector3"then
                local launches=state.LaunchCurves or {}
                for i=#launches,1,-1 do
                    local launch=launches[i]
                    if os.clock()-launch.At<.3 and(velocity-launch.Velocity).Magnitude<.1
                        and math.abs((charge or launch.Charge or 0)-(launch.Charge or 0))<.001 then
                        curve=launch.Curve
                        break
                    end
                end
            end
            return original(character,velocity,movement,curve,charge)
        end
    end)
    patch(modules.Ragdoll,"SetEnabled",function(original)
        return function(character,enabled,...)
            if config.AntiRagdoll and character==local_player.Character and enabled then
                return original(character,false,...)
            end
            return original(character,enabled,...)
        end
    end)
    for _, name in {"GetCameraAimRay", "GetCameraAimRayWithoutHit"} do
        patch(modules.Reticle, name, function(original)
            return function(...)
                local ray = original(...)
                return guarded("aim", aim_payload, ray) or ray
            end
        end)
    end
    patch(modules.Protocol,"Cancel",function(original)
        return function(command,...)
            if feintStyles then feintStyles.Clear()end
            if spinShot then spinShot.Clear()end
            state.LockedShotTarget=nil state.LockedShotGoal=nil state.ShotSolution=nil
            state.FeintActive=false state.FeintCommitted=false state.FeintBaseAim=nil
            state.FeintPrepared=nil state.FeintHoldUntil=nil state.FeintReleaseInput=nil
            return original(command,...)
        end
    end)
    for _, name in {"Start", "Update", "Release", "Send", "LockAim"} do
        patch(modules.Protocol, name, function(original)
            return function(command, ...)
                if state.AutoKickTarget then return original(command,...)end
                if type(command)=="table" and command.PassType=="Shot" then
                    if name=="Start" and not state.MagnetSteal and not state.FlickTechShot then
                        state.LockedShotTarget=nil state.LockedShotGoal=nil
                        begin_shot_feint()
                    end
                    if name=="LockAim" or name=="Release" then
                        state.FeintCommitted=true state.ShotSolution=nil
                        if not state.LockedShotTarget then
                            state.LockedShotTarget=shot_target() state.LockedShotGoal=state.TargetGoal
                        end
                    end
                end
                if(name=="LockAim"or name=="Release")and spinShot then spinShot.Finish()end
                guarded("command aim", rewrite_command, command)
                if name=="Start"and type(command)=="table"and command.PassType=="Shot"and spinShot then
                    guarded("spin shoot",spinShot.Begin,command.AimDirection)
                end
                if name=="Release"and type(command)=="table"then
                    if not state.MagnetSteal then state.LastShotTarget=shot_target() state.LastShotAt=os.clock() end
                end
                local result=table.pack(original(command,...))
                if name=="Release"and type(command)=="table"and command.PassType=="Shot"then
                    if state.FlickVolley then state.FlickVolleyReleasedAt=os.clock() end
                    state.FlickVolley=false state.FlickShotTarget=nil state.FlickGoal=nil
                    state.VolleyTarget=nil state.VolleyGoal=nil
                    state.ShotStartedWithBall=nil
                    if spinShot then spinShot.Clear()end
                    state.NativeCurve=nil
                    state.LockedShotTarget=nil state.LockedShotGoal=nil
                    state.FeintReleaseInput=nil state.FeintHoldUntil=nil
                    if feintStyles then feintStyles.Clear()end
                end
                return table.unpack(result,1,result.n)
            end
        end)
    end
    patch(modules.DodgeAction,"GetDashDirection",function(original)
        return function(character,...)
            local direction=original(character,...)
            if character==local_player.Character and state.AutomaticDribble and state.DribbleDirection then
                return state.DribbleDirection
            end
            if character==local_player.Character and(state.AutomaticDribble or state.LateCancelExecuting)
                and(typeof(direction)~="Vector3"or direction.Magnitude<.001)then
                local root=local_root()
                return root and flat(root.CFrame.LookVector)or direction
            end
            return direction
        end
    end)
    patch(modules.Dodge,"HandleInputBegan",function(original)
        lateCancel.Bind(original,nil)
        return function(input,processed,...)
            if lateCancel.Queue(input,processed)then return true end
            return original(input,processed,...)
        end
    end)
    patch(modules.Dodge,"HandleInputEnded",function(original)
        lateCancel.Bind(nil,original)
        return function(input,...)
            if lateCancel.EndDribble(input)then return true end
            return original(input,...)
        end
    end)
    patch(modules.ClientShoot,"CancelCharge",function(original)
        return function(...)
            if feintStyles then feintStyles.Clear()end
            if spinShot then spinShot.Clear()end
            lateCancel.Clear(false)
            return original(...)
        end
    end)
    patch(modules.ClientShoot, "HandleInputBegan", function(original)
        return function(input, processed, ...)
            if state.FlickTechShot or state.AutoKickStarting or is_goalkeeper()then return original(input,processed,...)end
            if config.FlickShot and modules.Controls.IsInput("Kick",input)then
                state.FlickInputAt=os.clock()
                state.FlickInputProcessed=processed
            end
            if not processed and modules.Controls.IsInput("Kick", input) then
                if not modules.ClientShoot.IsCharging() then
                    lateCancel.BeginShot()
                    state.FeintActive, state.FeintSide, state.FeintCommitted, state.FeintRealTarget = false, nil, false, nil
                    state.ShotRandomSeed=math.random(1,2147483646)
                    state.ShotStartedWithBall=owns_ball()
                end
                if begin_shot_flick()then return true end
                state.ShotInput = input
                state.FullChargeAt = nil
            end
            return original(input, processed, ...)
        end
    end)
    patch(modules.ClientShoot, "HandleInputEnded", function(original)
        return function(input, ...)
            local kickInput=input~=nil and modules.Controls.IsInput("Kick",input)
            if not kickInput or(state.ShotInput and state.ShotInput~=input)then return original(input,...)end
            if spinShot then spinShot.Finish()end
            if state.FlickTechShot or state.AutoKickInput or is_goalkeeper()then return original(input,...)end
            if modules.Controls.IsInput("Kick",input)and lateCancel.AutoQueue()then return true end
            if modules.Controls.IsInput("Kick",input)and config.FeintShot and state.FeintActive
                and not state.FeintCommitted and state.FeintHoldUntil and os.clock()<state.FeintHoldUntil
                and modules.ClientShoot.IsCharging()then
                state.FeintReleaseInput=input
                return true
            end
            if within_shoot_range() and (config.PerfectCharge or config.UnsavableShot) and not state.ReleasingPerfect and state.ShotInput == input and modules.ClientShoot.IsCharging() then
                return true
            end
            if state.ShotInput == input then state.FeintCommitted = true state.ShotSolution = nil state.ShotInput = nil end
            return original(input, ...)
        end
    end)
    patch(modules.ActionMovement, "GetJogWalkSpeed", function(original)
        return function(speed, has_ball)
            return original(speed, has_ball and not config.NoBallSlowdown)
        end
    end)
    patch(modules.ActionMovement, "GetRunWalkSpeed", function(original)
        return function(speed, has_ball)
            return original(speed, has_ball and not config.NoBallSlowdown)
        end
    end)
    patch(modules.ActionMovement, "GetChargingWalkSpeed", function(original)
        return function(speed, has_ball)
            if config.FullSpeedCharge then
                return modules.ActionMovement.GetJogWalkSpeed(speed, has_ball)
            end
            return original(speed, has_ball)
        end
    end)
    for _,name in {"GetDistance","GetStartupDashDistance"}do
        patch(modules.SlideTackle,name,function(original)
            return function(character,...)
                local distance=original(character,...)
                if character==local_player.Character and config.TackleSpeed then
                    distance*=math.clamp(config.TackleSpeedMultiplier,1,1.5)
                end
                return distance
            end
        end)
    end
    patch(modules.SlideTackle,"Run",function(original)
        return function(root,direction,options,...)
            local target=state.PendingTackleTarget
            local cleanup
            if root==local_root()and target and config.TackleMode=="Blatant"and type(options)=="table"then
                if state.TackleSteerCleanup then state.TackleSteerCleanup()end
                options=table.clone(options)
                local getDirection,finish=options.GetDirection,options.Finish
                local started=os.clock()
                local active=true
                local function clear()
                    if not active then return end
                    active=false
                    pcall(modules.TurnControl.ReleaseAutoRotate,"AxisTackleAim")
                    if state.TackleSteerCleanup==clear then state.TackleSteerCleanup=nil end
                end
                cleanup=clear
                state.TackleSteerCleanup=clear
                local duration=modules.SlideTackle.Constants.HitboxDelaySeconds
                    +modules.SlideTackle.Constants.HitboxSeconds
                    +(modules.SlideTackle.Constants.CounterHitGraceSeconds or 0)
                task.delay(duration+.05,clear)
                options.GetDirection=function(...)
                    local native=direction
                    if getDirection then
                        local ok,value=pcall(getDirection,...)
                        if ok and typeof(value)=="Vector3"and value.Magnitude>.001 then native=value
                        elseif not ok then state.Errors["native tackle direction"]=tostring(value)clear()end
                    end
                    if not active then return native end
                    local ok,forced=pcall(tackle_steering,root,target,os.clock()-started)
                    if ok and typeof(forced)=="Vector3"and forced.Magnitude>.001
                        and forced.X==forced.X and forced.Y==forced.Y and forced.Z==forced.Z then
                        return forced.Unit
                    end
                    if not ok then state.Errors["tackle steering"]=tostring(forced)end
                    clear()
                    return native
                end
                options.Finish=function(...)
                    clear()
                    if finish then return finish(...)end
                end
                local ok,initial=pcall(tackle_steering,root,target,0)
                if ok and typeof(initial)=="Vector3"and initial.Magnitude>.001 then direction=initial.Unit end
            end
            local result=table.pack(pcall(original,root,direction,options,...))
            if not result[1]then
                if cleanup then cleanup()end
                error(result[2],0)
            end
            return table.unpack(result,2,result.n)
        end
    end)
    patch(modules.Tackle, "HandleInputBegan", function(original)
        return function(input, processed)
            local root = local_root()
            if (state.AutomaticTackleDirection or config.TackleAimbot or config.TackleClosest or (config.KeeperAutoTackle and is_goalkeeper())) and root and not processed and modules.Controls.IsInput("Tackle", input) then
                local closest=config.TackleClosest and not state.AutomaticTackleDirection
                local range=is_goalkeeper()and config.KeeperTackleRange or config.TackleRange
                local enemy=enemy_near(root.Position,closest and range or config.TackleRange+8)
                if closest then
                    if enemy then enemy=table.clone(enemy)enemy.ClosestTackle=true end
                else
                    local owner=modules.Renderer.GetOwnedUserId()
                    for _,actor in state.Actors do
                        if actor.UserId==owner and not actor.Friendly then enemy=actor break end
                    end
                end
                state.PendingTackleTarget=enemy
                state.TackleDirection = state.AutomaticTackleDirection or tackle_intercept(root,enemy)
                    or(enemy and flat(enemy.Root.Position+enemy.Root.AssemblyLinearVelocity*.1-root.Position))
            end
            local result = table.pack(pcall(original, input, processed))
            state.TackleDirection = nil state.PendingTackleTarget=nil
            if not result[1] then error(result[2], 0) end
            return table.unpack(result, 2, result.n)
        end
    end)
    patch(modules.CharacterControllers, "GetMoveCommand", function(original)
        state.ReadManualMove=original
        return function(character, ...)
            if character == local_player.Character then
                if state.CatchDirection then return state.CatchDirection end
                if state.TackleDirection then return state.TackleDirection end
                if state.DribbleDirection then return state.DribbleDirection end
                if state.MoveDirection then
                    local manual=original(character,...)
                    if typeof(manual)=="Vector3"and manual.Magnitude>.05 then return manual end
                    return state.MoveDirection
                end
            end
            return original(character, ...)
        end
    end)
    patch(modules.CharacterControllers, "SetMoveCommand", function(original)
        return function(character, direction, look, rotate)
            if character==local_player.Character and state.MoveDirection and direction.Magnitude<.05 then
                direction = state.MoveDirection
            end
            return original(character, direction, look, rotate)
        end
    end)
    patch(modules.Dive, "GetDirectionChoice", function(original)
        return function(direction, camera, fallback)
            if config.AutoGoalkeeper and config.KeeperMode=="Silent"and is_goalkeeper()
                and not state.AutomaticDiveThread and silent_keeper_dive then
                local assisted=silent_keeper_dive(function()return state.DiveDirection end)
                if typeof(assisted)=="Vector3"then
                    state.DiveDirection=assisted state.AutomaticDiveThread=coroutine.running()
                    state.SilentDiveThread=coroutine.running()
                end
            end
            if state.DiveDirection and state.AutomaticDiveThread==coroutine.running() then
                local choice = original(state.DiveDirection, camera, fallback)
                state.DiveChoice = choice
                return choice
            end
            return original(direction, camera, fallback)
        end
    end)
    patch(modules.Dive, "GetWorldDirection", function(original)
        return function(...)
            if state.DiveDirection and state.AutomaticDiveThread==coroutine.running()then return state.DiveDirection end
            return original(...)
        end
    end)
    patch(modules.Dive, "Run", function(original)
        return function(root, humanoid, choice, get_camera, options)
            if state.DiveDirection and root == local_root() and state.AutomaticDiveThread == coroutine.running() then
                local direction = state.DiveDirection
                local right = Vector3.new(-direction.Z, 0, direction.X)
                local forward = (direction * choice.Forward - right * choice.Right).Unit
                get_camera = function() return CFrame.lookAt(root.Position, root.Position + forward) end
            end
            if state.SilentDiveThread==coroutine.running()then
                options=type(options)=="table"and table.clone(options)or {}
                options.Assist=type(options.Assist)=="table"and table.clone(options.Assist)or {}
                if type(state.DiveAssistOverride)=="table"then
                    for k,v in pairs(state.DiveAssistOverride)do
                        options.Assist[k]=v
                    end
                else
                    if config.KeeperMode=="Silent"then
                        options.Assist.YawRadians=0
                        options.OnCurveUpdated=nil
                    end
                    if not config.SilentDiveBoost and type(state.DiveTargetDistance)=="number"then
                        local base=modules.Dive.GetDistance(root.Parent)
                        local desired=math.clamp(state.DiveTargetDistance,4,base)
                        if desired<base-1.5 then
                            options.Assist.ExtraDistance=desired-base
                            options.Assist.TravelScale=math.clamp((options.Assist.TravelScale or 1)*math.sqrt(desired/base),.65,1.35)
                        end
                    end
                end
                if config.SilentDiveBoost then
                    local boost=math.clamp(tonumber(config.SilentDiveBoostMultiplier)or 1.2,1,2)
                    local base=modules.Dive.GetDistance(root.Parent)
                    local extra=options.Assist.ExtraDistance or 0
                    options.Assist.ExtraDistance=(base+extra)*boost-base
                    options.Assist.TravelScale=(options.Assist.TravelScale or 1)*math.sqrt(boost)
                end
                local result=table.pack(pcall(original,root,humanoid,choice,get_camera,options))
                state.SilentDiveThread=nil state.AutomaticDiveThread=nil state.DiveDirection=nil state.DiveChoice=nil state.DiveAssistOverride=nil state.DiveTargetDistance=nil
                if not result[1]then error(result[2],0)end
                return table.unpack(result,2,result.n)
            end
            return original(root, humanoid, choice, get_camera, options)
        end
    end)
    patch(modules.TurnControl, "HasAutoRotateLock", function(original)
        return function(...)
            if state.DiveDirection and state.AutomaticDiveThread==coroutine.running() then return true end
            return original(...)
        end
    end)

    patch(modules.ClientShoot,"UpdateChargePath",function(original)
        return function(...)
            local previous=state.SpinPreviewComputing
            state.SpinPreviewComputing=true
            local result=table.pack(pcall(original,...))
            state.SpinPreviewComputing=previous
            if not result[1]then error(result[2],0)end
            return table.unpack(result,2,result.n)
        end
    end)

end

local function create(class_name, properties, parent)
    local object = Instance.new(class_name)
    for key, value in properties do object[key] = value end
    object.Parent = parent
    return object
end

local world = create("Folder", {Name = "AxisSoccerVisuals"}, workspace)
state.World = world
local hazard_objects={}
local function update_hazards()
    local misc=workspace:FindFirstChild("Misc")
    local folder=misc and misc:FindFirstChild("Items")
    local active={}
    if folder and (config.HazardShield or config.HazardESP) then
        for _,item in ipairs(folder:GetChildren())do
            local id=item:GetAttribute("PlacedItemId")
            if id=="landmines" or id=="oilspill" or id=="oil_spill" or id=="barricades" then
                local part=item:FindFirstChild("Center") or item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
                if part and part:IsA("BasePart") then
                    active[item]=true
                    local entry=hazard_objects[item]
                    if not entry then
                        local shield=create("Part",{Name="HazardShield",Anchored=true,
                            CanCollide=true,CanTouch=false,CanQuery=false,Transparency=1},world)
                        local highlight=create("Highlight",{Adornee=item,
                            DepthMode=Enum.HighlightDepthMode.AlwaysOnTop},world)
                        entry={Shield=shield,Highlight=highlight}
                        hazard_objects[item]=entry
                    end
                    local size=part.Size
                    entry.Shield.Size=config.HazardMode=="Walk Over"
                        and Vector3.new(math.max(size.X,5),.4,math.max(size.Z,5))
                        or Vector3.new(math.max(size.X,5),4,math.max(size.Z,5))
                    entry.Shield.CFrame=part.CFrame*CFrame.new(0,
                        config.HazardMode=="Walk Over" and 2 or 1.5,0)
                    entry.Shield.CanCollide=config.HazardShield and id~="barricades"
                    entry.Highlight.Enabled=config.HazardESP
                    entry.Highlight.FillColor=config.HazardColor
                    entry.Highlight.OutlineColor=config.HazardColor
                end
            end
        end
    end
    for item,entry in pairs(hazard_objects)do
        if not active[item] then
            entry.Shield:Destroy()
            entry.Highlight:Destroy()
            hazard_objects[item]=nil
        end
    end
end
local overlay = create("ScreenGui", {
    Name = "AxisSoccerOverlay", ResetOnSpawn = false,
    IgnoreGuiInset = true, DisplayOrder = 90, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, gui_parent)
local esp_entries = {}
local path_lines = {}
local bounce_labels = {}

local function label(parent, text, color)
    return create("TextLabel", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Text = text, TextColor3 = color, TextSize = 12,
        Font = Enum.Font.GothamMedium, TextStrokeColor3 = Color3.new(0, 0, 0),
        TextStrokeTransparency = 0.2, Size = UDim2.fromOffset(200, 20),
        AnchorPoint = Vector2.new(0.5, 1), ZIndex = 3,
    }, parent)
end

local function line(parent, color, thickness)
    return create("Frame", {
        BackgroundColor3 = color, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(1, thickness or 1),
        Visible = false, ZIndex = 1,
    }, parent)
end

local function set_line(object, a, b, color, thickness)
    local delta = b - a
    object.Position = UDim2.fromOffset((a.X + b.X) * 0.5, (a.Y + b.Y) * 0.5)
    object.Size = UDim2.fromOffset(delta.Magnitude, thickness or 1)
    object.Rotation = math.deg(math.atan2(delta.Y, delta.X))
    object.BackgroundColor3 = color
    object.Visible = true
end

local shot_marker = create("Frame", {
    Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1, Visible = false, ZIndex = 5,
}, overlay)
create("UICorner", {CornerRadius = UDim.new(1, 0)}, shot_marker)
local shot_stroke = create("UIStroke", {Color = config.PathColor, Thickness = 2}, shot_marker)
local shot_label = label(shot_marker, "SHOT", config.PathColor)
shot_label.Position = UDim2.new(0.5, 0, 0, -4)
local landing_marker = create("Part", {
    Name = "Landing", Anchored = true, CanCollide = false, CanTouch = false,
    CanQuery = false, Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon,
    Size = Vector3.new(0.06, 3, 3), Color = config.PathColor, Transparency = 1,
}, world)
local landing_label = label(overlay, "", config.PathColor)
landing_label.Visible = false
local fov_circle = create("Frame", {
    BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
    Visible = false, ZIndex = 1,
}, overlay)
create("UICorner", {CornerRadius = UDim.new(1, 0)}, fov_circle)
create("UIStroke", {Color = Color3.fromRGB(215, 220, 233), Thickness = 1, Transparency = 0.35}, fov_circle)
local ball_label = label(overlay, "BALL", config.BallColor)
ball_label.Visible = false

local function entry_for(key)
    local entry = esp_entries[key]
    if entry then return entry end
    local frame = create("Frame", {
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
    }, overlay)
    local box = create("Frame", {
        BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
    }, frame)
    local stroke = create("UIStroke", {Thickness = 1, Color = config.EnemyColor}, box)
    entry = {Frame = frame, Box = box, Stroke = stroke, Label = label(frame, "", config.EnemyColor), Tracer = line(overlay, config.EnemyColor)}
    entry.Label.Position = UDim2.new(0.5, 0, 0, -3)
    esp_entries[key] = entry
    return entry
end

local function refresh_items()
    local items, seen = {}, {}
    local misc = workspace:FindFirstChild("Misc")
    local folder = misc and misc:FindFirstChild("Items")
    local function add(object, kind)
        if seen[object] or not (object:IsA("Model") or object:IsA("BasePart")) then return end
        seen[object] = true
        local name = object.Name
        if not kind then
            if name:find("ItemBox") or collection_service:HasTag(object, "GameplayItemBox") then
                kind = "ItemBoxESP"
            elseif name:lower():find("projectile") or name:lower():find("rocket") then
                kind = "ProjectileESP"
            else
                kind = "WorldItemESP"
            end
        end
        items[#items + 1] = {Object = object, Kind = kind, Name = kind == "ItemBoxESP" and "ITEM BOX" or name:gsub("Projectile", "")}
    end
    if folder then for _, object in folder:GetChildren() do add(object) end end
    for _, object in collection_service:GetTagged("GameplayItemBox") do add(object, "ItemBoxESP") end
    state.Items = items
end

local function project(camera, position)
    local point, visible = camera:WorldToViewportPoint(position)
    return Vector2.new(point.X, point.Y), visible and point.Z > 0
end

local function render_esp()
    local camera = workspace.CurrentCamera
    local root = local_root()
    if not camera then return end
    for _, entry in esp_entries do
        entry.Seen = false
        entry.Frame.Visible = false
        entry.Tracer.Visible = false
        if entry.Cham then entry.Cham.Enabled = false end
    end
    local origin = root and root.Position or camera.CFrame.Position
    player_visuals.Render(camera,origin)
    for _, item in state.Items do
        local object = item.Object
        if config[item.Kind] and object.Parent then
            local position = object:IsA("BasePart") and object.Position or object:GetPivot().Position
            local distance = (position - origin).Magnitude
            if distance <= config.ESPDistance then
                local entry = entry_for(object)
                entry.Seen = true
                local p, visible = project(camera, position)
                if visible then
                    entry.Frame.Visible = true
                    entry.Frame.Position = UDim2.fromOffset(p.X, p.Y)
                    entry.Frame.Size = UDim2.fromOffset(0, 0)
                    entry.Box.Visible = false
                    entry.Label.TextColor3 = item.Kind=="ItemBoxESP"and config.ItemBoxColor or item.Kind=="ProjectileESP"and config.ProjectileColor or config.ItemColor
                    entry.Label.Text = string.format("%s  %dm", item.Name, math.floor(distance / 3.57))
                end
            end
        end
    end
    for key, entry in esp_entries do
        if not entry.Seen then
            entry.Frame:Destroy()
            entry.Tracer:Destroy()
            if entry.Cham then entry.Cham:Destroy() end
            esp_entries[key] = nil
        end
    end
    ball_label.Visible = false
    local position = modules.Renderer.GetPosition()
    if config.BallESP and position and (position - origin).Magnitude <= config.ESPDistance then
        local p, visible = project(camera, position)
        ball_label.Visible = visible
        ball_label.Position = UDim2.fromOffset(p.X, p.Y - 12)
        ball_label.TextColor3 = config.BallColor
        ball_label.Text = string.format("BALL  %dm", math.floor((position - origin).Magnitude / 3.57))
    end
    shot_marker.Visible = false
    if config.ShotPreview and state.ShotTarget then
        local p, visible = project(camera, state.ShotCrossing or state.ShotTarget)
        shot_marker.Position = UDim2.fromOffset(p.X, p.Y)
        shot_marker.Visible = visible
        shot_stroke.Color = config.ShotColor
        shot_label.TextColor3 = config.ShotColor
    end
    fov_circle:FindFirstChildOfClass("UIStroke").Color=config.ItemFOVColor
    fov_circle.Visible = config.ShowItemFOV and config.ItemAimbot
    fov_circle.Position = UDim2.fromOffset(camera.ViewportSize.X * modules.Reticle.GunScreenPosition.X, camera.ViewportSize.Y * modules.Reticle.GunScreenPosition.Y)
    fov_circle.Size = UDim2.fromOffset(config.ItemAimFOV * 2, config.ItemAimFOV * 2)
    for _, segment in path_lines do segment.Visible = false end
    for _, marker in bounce_labels do marker.Visible = false end
    if config.FlightPath then
        local a,a_visible
        if state.Points[1]then a,a_visible=project(camera,state.Points[1])end
        for i = 2, #state.Points do
            local b, b_visible = project(camera, state.Points[i])
            if a_visible and b_visible then
                local segment = path_lines[i - 1]
                if not segment then
                    segment = line(overlay, config.PathColor, 2)
                    path_lines[i - 1] = segment
                end
                set_line(segment, a, b, config.PathColor, 2)
            end
            a,a_visible=b,b_visible
        end
        if config.FlightPathText then for i,position in ipairs(state.Bounces)do
            local marker=bounce_labels[i]
            if not marker then marker=label(overlay,"BOUNCE",config.PathColor)bounce_labels[i]=marker end
            local point,visible=project(camera,position)
            marker.Position=UDim2.fromOffset(point.X,point.Y-8)
            marker.TextColor3=config.PathColor
            marker.Visible=visible
        end end
    end
    landing_label.Visible = false
    landing_marker.Transparency = 1
    if config.LandingMarker and state.Landing then
        local hit = state.Landing
        local normal = hit.Normal or Vector3.yAxis
        local point = hit.Position - normal * modules.Physics.BallRadius + normal * 0.06
        landing_marker.CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(0, math.pi * 0.5, 0)
        landing_marker.Color = config.LandingColor
        landing_marker.Transparency = 0.25
        local p, visible = project(camera, point)
        landing_label.Position = UDim2.fromOffset(p.X, p.Y - 10)
        landing_label.TextColor3 = config.LandingColor
        landing_label.Text = string.format("LAND  %.1fs", math.max(0, hit.Time - modules.Clock.GetSmoothedServerTime()))
        landing_label.Visible = visible and config.FlightPathText
    end
end

local function update_prediction()
    if not is_goalkeeper()then return fieldTracking.Update(state,config,mobile_device)end
    if not (config.FlightPath or config.LandingMarker or config.AutoGoalkeeper or config.BallMagnet) then
        table.clear(state.Points)
        table.clear(state.Bounces)
        state.Landing = nil
        return
    end
    local ball_state, boundary = modules.Renderer.GetAuthoritativeMovementState()
    local now = modules.Clock.GetSmoothedServerTime()
    if not ball_state or not boundary or modules.Renderer.GetOwnedUserId() then
        if state.Crossing and modules.Renderer.GetOwnedUserId() then
            state.KeeperInterceptedAt=os.clock()
        end
        table.clear(state.Points)
        table.clear(state.Bounces)
        state.Landing = nil
        state.Crossing = nil
        return
    end
    local current = modules.Physics.GetStateAtTime(ball_state, now, boundary)
    state.BallState = current
    state.Boundary = boundary
    state.BallTime = now
    local prediction_clock=os.clock()
    local visual_changed=state.PathEnabled~=config.FlightPath or state.PathSeconds~=config.FlightPathSeconds
        or state.LandingEnabled~=config.LandingMarker
    local refresh_visual=visual_changed or prediction_clock>=(state.NextPathAt or 0)
    if not config.FlightPath then table.clear(state.Points)table.clear(state.Bounces)end
    if not config.LandingMarker then state.Landing=nil end
    if refresh_visual and config.FlightPath then
        table.clear(state.Points)
        table.clear(state.Bounces)
        state.Points[1] = current.Position
        local sample = current
        local step = math.max(mobile_device and .1 or .06,config.FlightPathSeconds/(mobile_device and 40 or 72))
        for i = 1, math.ceil(config.FlightPathSeconds / step) do
            local before=sample
            sample = modules.Physics.GetStateAtTime(sample, now + i * step, boundary)
            state.Points[#state.Points + 1] = sample.Position
            if before.Velocity.Y<-.5 and sample.Velocity.Y>.5 then
                state.Bounces[#state.Bounces+1]=sample.Position
            end
            if sample.Mode == "Resting" then break end
        end
    end
    if refresh_visual then
        state.Landing = config.LandingMarker and modules.Physics.GetLanding(current,boundary,now,config.FlightPathSeconds)or nil
        state.NextPathAt=prediction_clock+(mobile_device and .15 or .1)
        state.PathEnabled=config.FlightPath state.PathSeconds=config.FlightPathSeconds state.LandingEnabled=config.LandingMarker
    end
    state.Crossing = nil
    if config.AutoGoalkeeper and is_goalkeeper() then
        local kicker = current.LastKickerUserId or state.LastBallCarrier
        local friendlyPass = false
        if kicker then
            for _, actor in ipairs(state.Actors) do
                if actor.UserId == kicker and actor.Friendly then
                    friendlyPass = true
                    break
                end
            end
        end
        local goal = not friendlyPass and goal_for(true) or nil
        if goal then
            local mouth=get_mouth(goal)
            local root=local_root()
            if mouth and root and current.Velocity:Dot(mouth.Forward)<-.1 then
                local goalPos,goalTime=modules.Physics.GetFirstBoxEntry(current,boundary,goal,now,3.5,false)
                if goalPos and goalTime then
                    local lateral=Vector3.new(-mouth.Forward.Z,0,mouth.Forward.X)
                    local depth=math.clamp((root.Position-mouth.PlanePosition):Dot(mouth.Forward),1,8)
                    local plane=mouth.PlanePosition+mouth.Forward*depth
                    local center=Vector3.new(plane.X,(mouth.BottomY+mouth.TopY)*.5,plane.Z)
                    local box={CFrame=CFrame.lookAt(center,center+mouth.Forward),Size=Vector3.new(mouth.HalfWidth*2,mouth.TopY-mouth.BottomY,.8)}
                    local position,time=modules.Physics.GetFirstBoxEntry(current,boundary,box,now,3.5,false)
                    if not position or not time or time>goalTime then
                        position,time,box=goalPos,goalTime,goal
                    end
                    local lat=math.clamp((position-mouth.PlanePosition):Dot(lateral),-(mouth.HalfWidth-.35),mouth.HalfWidth-.35)
                    local fwd=(position-mouth.PlanePosition):Dot(mouth.Forward)
                    local clamped=mouth.PlanePosition+lateral*lat+mouth.Forward*math.max(0,fwd)
                    clamped=Vector3.new(clamped.X,math.clamp(position.Y,mouth.BottomY,mouth.TopY),clamped.Z)
                    state.Crossing={Position=clamped,Time=time,Box=box,CalculatedAt=os.clock()}
                end
            end
        end
    end
end

local function is_friendly_user(userId)
    if not userId then return false end
    for _,actor in ipairs(state.Actors)do
        if actor.UserId==userId and actor.Friendly then return true end
    end
    return false
end

local flying_item_ids={jetpack=true,shotgun=true,bazooka=true,grapplingHook=true,sledgehammer=true,rocketPunch=true}
local function opt_module(path)
    local ok,res=pcall(module,path)
    return ok and res or nil
end
local jetpack_motion=opt_module("Modules.Actions.JetpackMotion")
local grapple_motion=opt_module("Modules.Items.GrappleMotion")

local function is_flying_jump_actor(actor,root,mouth)
    if not actor or not actor.Character or not actor.Root or not actor.Root.Parent then return false end
    if jetpack_motion and type(jetpack_motion.IsActive)=="function"then
        local ok,active=pcall(jetpack_motion.IsActive,actor.Character)
        if ok and active then return true end
    end
    if grapple_motion and type(grapple_motion.IsActive)=="function"then
        local ok,active=pcall(grapple_motion.IsActive,actor.Character)
        if ok and active then return true end
    end
    local itemId=actor.Character:GetAttribute("ItemId")
    local hasFlyingItem=type(itemId)=="string"and flying_item_ids[itemId]
    if not hasFlyingItem then
        for _,child in ipairs(actor.Character:GetChildren())do
            local cid=child:GetAttribute("ItemId")
            if type(cid)=="string"and flying_item_ids[cid]then hasFlyingItem=true break end
            local cname=string.lower(child.Name)
            if cname:find("jetpack")or cname:find("shotgun")or cname:find("bazooka")or cname:find("rocket")or cname:find("grapple")or cname:find("sledge")then
                hasFlyingItem=true break
            end
        end
    end
    local dy=actor.Root.Position.Y-(mouth and mouth.BottomY or root.Position.Y)
    local vy=actor.Root.AssemblyLinearVelocity.Y
    if hasFlyingItem and (dy>3 or vy>8)then return true end
    if dy>4.8 and (vy>8 or actor.Root.AssemblyLinearVelocity.Magnitude>28)then return true end
    return false
end

silent_keeper_dive=function(original,...)
    if not is_goalkeeper()or owns_ball()or not can_act()then return original(...)end
    local root=local_root()
    if not root or modules.Dive.IsDiveConstraintActive(root)or modules.Tackle.IsSlideTackling()then return original(...)end
    update_prediction()
    local crossing=state.Crossing
    local now=modules.Clock.GetSmoothedServerTime()
    local carrier=modules.Renderer.GetOwnedUserId()
    if carrier and is_friendly_user(carrier)then return original(...)end
    local goal=goal_for(true)
    if carrier then
        local position=goal and keeper_charge_crossing(goal,carrier)
        if position then crossing={Position=position,Time=now+.3}end
    end
    if not crossing or crossing.Time<=now or crossing.Time-now>3.5 then return original(...)end
    local ball,boundary=modules.Renderer.GetAuthoritativeMovementState()
    local current=ball and boundary and modules.Physics.GetStateAtTime(ball,now,boundary)
    if not goal or(not current and not carrier)then return original(...)end
    local kicker=current and (current.LastKickerUserId or state.LastBallCarrier) or carrier
    if not carrier and is_friendly_user(kicker)then return original(...)end
    local receiver=not carrier and likely_redirect_receiver(current,boundary,crossing,now,goal)
    if receiver then return original(...)end
    local mouth=get_mouth(goal)
    if not mouth then return original(...)end
    local outward=flat(mouth.Forward)
    if not outward then return original(...)end
    local offset=crossing.Position-root.Position
    local retreat=offset:Dot(outward)
    if retreat<0 then offset=offset-outward*retreat end
    local direction=flat(offset)or outward
    if not direction then return original(...)end
    local assistInfo
    if not carrier and current and boundary and modules.DiveAssist and type(modules.DiveAssist.GetAssist)=="function"then
        local ok_a,info=pcall(modules.DiveAssist.GetAssist,current,boundary,root,direction,now)
        if ok_a and type(info)=="table"then assistInfo=info end
    end
    local priorDirection,priorThread=state.DiveDirection,state.AutomaticDiveThread
    local priorTarget,priorAssist=state.DiveTargetDistance,state.DiveAssistOverride
    state.DiveDirection=direction state.AutomaticDiveThread=coroutine.running()
    state.DiveTargetDistance=Vector3.new(offset.X,0,offset.Z).Magnitude
    state.DiveAssistOverride=assistInfo
    local result=table.pack(pcall(original,...))
    state.DiveDirection=priorDirection state.AutomaticDiveThread=priorThread state.DiveTargetDistance=priorTarget state.DiveAssistOverride=priorAssist state.DiveChoice=nil
    if not result[1]then error(result[2],0)end
    return table.unpack(result,2,result.n)
end

local function attempt_keeper_dive(direction,targetPosition,assistOverride)
    if not direction or os.clock()<(state.KeeperNextDiveAt or 0)then return false end
    local root=local_root()
    state.DiveDirection=direction
    state.AutomaticDiveThread=coroutine.running()
    state.DiveAssistOverride=assistOverride
    if root and typeof(targetPosition)=="Vector3"then
        local d=targetPosition-root.Position
        state.DiveTargetDistance=Vector3.new(d.X,0,d.Z).Magnitude
    else
        state.DiveTargetDistance=nil
    end
    local accepted=guarded("keeper dive",modules.Keeper.Dive)
    state.DiveDirection=nil
    state.AutomaticDiveThread=nil
    state.DiveAssistOverride=nil
    state.DiveTargetDistance=nil
    state.DiveChoice=nil
    state.KeeperNextDiveAt=os.clock()+(accepted and modules.Dive.Constants.RepeatDelaySeconds or .25)
    return accepted==true
end

keeper_charge_crossing=function(goal,carrier)
    if not carrier or type(debug.getupvalues)~="function"then return nil end
    if not state.KeeperChargeSessions then
        local ok,values=pcall(debug.getupvalues,modules.TackleEffects.UpdateChargePaths)
        if ok and type(values)=="table"then
            for _,value in pairs(values)do
                if type(value)=="table"then
                    local key,entry=next(value)
                    if key==nil or (type(key)=="number"and type(entry)=="table"and entry.Preview~=nil)then
                        state.KeeperChargeSessions=value
                        break
                    end
                end
            end
        end
    end
    local sessions=state.KeeperChargeSessions
    local session=sessions and sessions[carrier]
    if type(session)~="table"or session.PassType~="Shot"or typeof(session.SolvedVelocity)~="Vector3"then return nil end
    local character
    for _,actor in ipairs(state.Actors)do
        if actor.UserId==carrier and not actor.Friendly then character=actor.Character break end
    end
    if not character or session.Character~=character then return nil end
    local launch=session.SolvedLaunchPosition or session.LaunchPosition
    if typeof(launch)~="Vector3"then return nil end
    local boundary=modules.Renderer.GetMatchBoundaryWorld()
    local lobby=workspace:FindFirstChild("Lobby")
    if lobby and goal:IsDescendantOf(lobby)then boundary=modules.PracticeBoundary.GetIfReady()or boundary end
    if not boundary then return nil end
    local now=modules.Clock.GetSmoothedServerTime()
    local ok,position=pcall(function()
        local ball=modules.Physics.NewState(launch,session.SolvedVelocity,modules.Physics.BallRadius,now,session.SolvedSpin or Vector3.zero)
        return modules.Physics.GetFirstBoxEntry(ball,boundary,goal,now,2.5,false)
    end)
    if ok and typeof(position)=="Vector3"then return position,session.AimLockedAt~=nil end
    return nil
end

local function keeper_position_step(root,goal,mouth,carrier)
    if not config.KeeperAutoPosition then return false end
    local forward=mouth.Forward
    local mouthPosition=mouth.PlanePosition
    if modules.Practice.IsActive()or modules.Practice.IsInWing()then
        local center,count=Vector3.zero,0
        for _,other in ipairs(modules.Practice.GetGoalParts()or {})do
            if other~=goal and other.Parent and other.Parent.Name~="Defence"then
                center+=other.Position
                count+=1
            end
        end
        if count>0 then forward=flat(center/count-goal.Position)or forward end
        local extent=(math.abs(goal.CFrame.RightVector:Dot(forward))*goal.Size.X
            +math.abs(goal.CFrame.UpVector:Dot(forward))*goal.Size.Y
            +math.abs(goal.CFrame.LookVector:Dot(forward))*goal.Size.Z)*.5
        mouthPosition=goal.Position+forward*extent
    end
    local lateral=Vector3.new(-forward.Z,0,forward.X)
    local threat
    if carrier then
        for _,actor in ipairs(state.Actors)do
            if actor.UserId==carrier and not actor.Friendly and actor.Root.Parent then
                threat=actor.Root.Position+actor.Root.AssemblyLinearVelocity*.12
                break
            end
        end
    elseif not owns_ball()then
        threat=modules.Renderer.GetPosition()
    end
    if threat and ((threat-mouthPosition).Magnitude>130 or (threat-mouthPosition):Dot(forward)<-2)then threat=nil end
    local lateralOffset=threat and (threat-mouthPosition):Dot(lateral)or 0
    local distance=threat and math.max(0,(threat-mouthPosition):Dot(forward))or 130
    local weight=math.clamp((130-distance)/115,0,1)
    local offset=math.clamp(lateralOffset*weight*.7,-mouth.HalfWidth*.75,mouth.HalfWidth*.75)
    local depth=math.clamp(config.KeeperArcDepth+weight*2,2,10)
    local shot,locked=keeper_charge_crossing(goal,carrier)
    if shot then
        local shotOffset=math.clamp((shot-mouthPosition):Dot(lateral),-mouth.HalfWidth*.85,mouth.HalfWidth*.85)
        offset=offset+(shotOffset-offset)*(locked and .9 or .7)
        depth=math.min(depth,config.KeeperArcDepth+1)
    end
    local target=mouthPosition+lateral*offset+forward*depth
    local now=os.clock()
    if state.KeeperPositionGoal~=goal then
        state.KeeperPositionGoal=goal
        state.KeeperPositionTarget=target
        state.KeeperPositionAt=now
        state.KeeperPositionMoving=false
    end
    local previous=state.KeeperPositionTarget or target
    local deltaTime=math.clamp(now-(state.KeeperPositionAt or now),0,.2)
    state.KeeperPositionAt=now
    local alpha=1-math.exp(-deltaTime/(shot and (locked and .08 or .12)or .18))
    local smoothed=previous:Lerp(target,alpha)
    if (smoothed-previous).Magnitude<.04 then smoothed=previous end
    state.KeeperPositionTarget=smoothed
    local delta=Vector3.new(smoothed.X-root.Position.X,0,smoothed.Z-root.Position.Z)
    local distanceToSpot=delta.Magnitude
    local stopBand=shot and .4 or .65
    local startBand=shot and .8 or 1.25
    if state.KeeperPositionMoving then
        if distanceToSpot<stopBand then state.KeeperPositionMoving=false end
    elseif distanceToSpot>startBand then
        state.KeeperPositionMoving=true
    end
    if state.KeeperPositionMoving and distanceToSpot>.01 then
        local desired=delta.Unit*math.clamp((distanceToSpot-.35)/3,0,1)
        local old=state.KeeperPositionDirection or desired
        local steering=old:Lerp(desired,1-math.exp(-deltaTime/(shot and .08 or .12)))
        state.KeeperPositionDirection=steering
        state.MoveDirection=steering
    else
        state.KeeperPositionDirection=nil
    end
    return true
end

likely_redirect_receiver=function(current,boundary,crossing,now,defendedGoal)
    if not config.KeeperAntiRedirect then return nil end
    local kicker=current.LastKickerUserId or state.LastBallCarrier
    if modules.Renderer.GetVolleyLockUserId then
        local ok_v,volleyUser=pcall(modules.Renderer.GetVolleyLockUserId)
        if ok_v and volleyUser and volleyUser~=kicker and not is_friendly_user(volleyUser)then
            for _,actor in ipairs(state.Actors)do
                if actor.UserId==volleyUser and actor.Root.Parent then
                    return {UserId=volleyUser,Time=now+.15,Position=current.Position,Kicker=kicker,Velocity=current.Velocity,Root=actor.Root}
                end
            end
        end
    end
    local cached=state.RedirectPrediction
    local spin=current.Spin or Vector3.zero
    if cached and not cached.Receiver and now-cached.At<.015 and cached.Kicker==kicker and cached.Goal==defendedGoal
        and(spin-cached.Spin).Magnitude<1
        and(current.Velocity-cached.Velocity).Magnitude<8 and(current.Position-cached.Position).Magnitude<3 then
        return cached.Receiver
    end
    local horizon=1.8
    local goalAt
    local m=defendedGoal and get_mouth(defendedGoal)
    if m then
        local center=Vector3.new(m.PlanePosition.X,(m.BottomY+m.TopY)*.5,m.PlanePosition.Z)
        local plane={CFrame=CFrame.lookAt(center,center+m.Forward),Size=Vector3.new(m.HalfWidth*2,m.TopY-m.BottomY,.05)}
        local _,time=modules.Physics.GetFirstBoxEntry(current,boundary,plane,now,horizon,false)
        goalAt=time
    end
    if crossing and crossing.Time then
        goalAt=goalAt and math.min(goalAt,crossing.Time+.05)or(crossing.Time+.05)
    end
    if goalAt then horizon=math.min(horizon,math.max(0,goalAt-now-.12))end
    if horizon<=.005 then return nil end
    local sessions=state.KeeperChargeSessions
    local receivers={}
    for _,actor in state.Actors do
        if not actor.Friendly and actor.UserId~=kicker and actor.Root.Parent
            and actor.Character.Parent and not actor.Character:GetAttribute("Ragdolled")then
            local session=sessions and sessions[actor.UserId]
            local chargingRedirect=type(session)=="table"and(session.PassType=="Shot"or session.AimLockedAt~=nil)
            local nearPost=m and (actor.Root.Position-m.PlanePosition):Dot(m.Forward)<=5.5
                and math.abs((actor.Root.Position-m.PlanePosition):Dot(m.Lateral))<=m.HalfWidth+6
            local distance=(actor.Root.Position-current.Position).Magnitude
            if not nearPost and distance<current.Velocity.Magnitude*horizon+(chargingRedirect and 24 or 16)then
                local queryRoot=modules.Receiving.GetCharacterRoot(actor.Character)or actor.Root
                local boxes={modules.Receiving.GetReceiveHitbox(actor.Character)}
                if modules.Hitboxes.Kick then boxes[#boxes+1]=modules.Hitboxes.Kick end
                if modules.Hitboxes.AirReceive then boxes[#boxes+1]=modules.Hitboxes.AirReceive end
                local pad=chargingRedirect and Vector3.new(8,8,8)or Vector3.new(6,6,6)
                for index,box in ipairs(boxes)do
                    boxes[index]={Size=box.Size+pad,CFrameOffset=box.CFrameOffset,Shape=box.Shape}
                end
                receivers[#receivers+1]={Actor=actor,Root=queryRoot,Hitboxes=boxes}
            end
        end
    end
    local found
    if #receivers>0 then
        local previous=current.Position
        local count=math.clamp(math.ceil(horizon/.05),8,mobile_device and 24 or 32)
        local step=horizon/count
        for i=1,count do
            local elapsed=i*step
            local sample=modules.Physics.GetStateAtTime(current,now+elapsed,boundary)
            if not sample then break end
            local segment=sample.Position-previous
            local firstAlpha
            for _,receiver in receivers do
                local actor=receiver.Actor
                local velocity=receiver.Root.AssemblyLinearVelocity
                if velocity.Magnitude>35 then velocity=velocity.Unit*35 end
                local before=previous-velocity*math.min(elapsed-step,.5)
                local after=sample.Position-velocity*math.min(elapsed,.5)
                for _,box in receiver.Hitboxes do
                    local alpha=modules.Hitboxes.GetSegmentEnterAlpha(receiver.Root,box,before,after)
                    if alpha and(not firstAlpha or alpha<firstAlpha)then
                        firstAlpha=alpha
                        found={UserId=actor.UserId,Time=now+elapsed-step+step*alpha,Position=previous+segment*alpha,Kicker=kicker,Velocity=current.Velocity,Root=receiver.Root}
                    end
                end
            end
            if found then break end
            previous=sample.Position
        end
    end
    state.RedirectPrediction={At=now,Kicker=kicker,Goal=defendedGoal,Spin=spin,Position=current.Position,Velocity=current.Velocity,Receiver=found}
    return found
end

local function keeper_step()
    if config.KeeperMode=="Silent"then return false end
    if not config.AutoGoalkeeper or not is_goalkeeper()or owns_ball()then return false end
    if modules.ClientShoot.IsCharging()or modules.Pass.IsCharging()or modules.Keeper.IsForcedClearActive()then return false end
    local crossing=state.Crossing
    local root=local_root()
    local goal=goal_for(true)
    if not root or not goal then return false end
    local mouth=get_mouth(goal)
    if not mouth then return false end
    local carrier=modules.Renderer.GetOwnedUserId()
    if carrier~=state.KeeperCarrier then
        if carrier and crossing then state.KeeperInterceptedAt=os.clock()end
        state.KeeperCarrier=carrier
        state.KeeperCarrierSince=os.clock()
    end
    if carrier then state.Crossing=nil end
    if carrier then
        state.LastBallCarrier=carrier state.RedirectPrediction=nil state.RedirectContact=nil
    end
    if state.RedirectReceiverUntil and os.clock()>state.RedirectReceiverUntil then
        state.RedirectReceiver=nil state.RedirectReceiverUntil=nil
    end
    if carrier and is_friendly_user(carrier)then
        state.RedirectReceiver=nil state.RedirectReceiverUntil=nil state.RedirectContact=nil
        return keeper_position_step(root,goal,mouth,carrier)
    end
    local contactDelay=.08
    if (config.KeeperDiveOnContact or config.AntiFlyingJump) and carrier and os.clock()-(state.KeeperCarrierSince or 0)>=contactDelay
        and not modules.Dive.IsDiveConstraintActive(root)
        and not modules.Tackle.IsSlideTackling()then
        local zone=goal.Parent and goal.Parent:FindFirstChild("Goalkeeper")
        local nearest,nearestDistance,nearestActor=nil,config.KeeperDiveRange,nil
        local ball=modules.Renderer.GetPosition()
        for _,actor in ipairs(state.Actors)do
            if actor.UserId==carrier and not actor.Friendly and actor.Root.Parent and actor.Character.Parent
                and not actor.Character:GetAttribute("Ragdolled")
                and (not ball or (ball-actor.Root.Position).Magnitude<=8)then
                local flying=config.AntiFlyingJump and is_flying_jump_actor(actor,root,mouth)
                if config.KeeperDiveOnContact or flying then
                    local predicted=actor.Root.Position+actor.Root.AssemblyLinearVelocity*(flying and math.max(config.KeeperContactLead,.14)or config.KeeperContactLead)
                    local inside=false
                    if zone and zone:IsA("BasePart")then
                        local p=zone.CFrame:PointToObjectSpace(predicted)
                        inside=math.abs(p.X)<=zone.Size.X*.5+(flying and 4 or 0)and math.abs(p.Z)<=zone.Size.Z*.5+(flying and 4 or 0)
                            and math.abs(p.Y)<=zone.Size.Y*.5+(flying and 18 or 4)
                    else
                        local relative=predicted-mouth.PlanePosition
                        inside=math.abs(relative:Dot(mouth.Lateral))<=mouth.HalfWidth+30
                            and math.abs(relative:Dot(mouth.Forward))<=35
                    end
                    if inside then
                        local delta=predicted-root.Position
                        local distance=Vector3.new(delta.X,0,delta.Z).Magnitude
                        local range=flying and (config.KeeperDiveRange+4) or config.KeeperDiveRange
                        if distance<range and distance<nearestDistance+(flying and 4 or 0)then
                            nearest,nearestDistance,nearestActor=predicted,distance,actor
                        end
                    end
                end
            end
        end
        if nearest then
            local direction=flat(nearest-root.Position)or mouth.Forward
            if direction and os.clock()>=(state.KeeperNextDiveAt or 0)then
                local bodyAssist
                if nearestActor and config.AntiFlyingJump and is_flying_jump_actor(nearestActor,root,mouth)then
                    if modules.DiveAssist and type(modules.DiveAssist.GetBodyAssist)=="function"then
                        local ok_b,ba=pcall(modules.DiveAssist.GetBodyAssist,root,direction,{
                            Position=nearestActor.Root.Position,
                            Velocity=nearestActor.Root.AssemblyLinearVelocity,
                            GroundY=mouth.BottomY
                        })
                        if ok_b and type(ba)=="table"then bodyAssist=ba end
                    end
                    if not bodyAssist and nearest.Y-root.Position.Y>2.5 then
                        local lift=math.clamp((nearest.Y-root.Position.Y)*3.2,6,18)
                        bodyAssist={InitialVerticalVelocity=modules.Dive.Constants.InitialVerticalVelocity+lift,Gravity=modules.Dive.Constants.GravityStudsPerSecondSquared}
                    end
                end
                return attempt_keeper_dive(direction,nearest,bodyAssist)
            end
        end
    end
    if carrier then return keeper_position_step(root,goal,mouth,carrier)end
    local ball_state,boundary=modules.Renderer.GetAuthoritativeMovementState()
    local now=modules.Clock.GetSmoothedServerTime()
    if not ball_state or not boundary or modules.Renderer.GetOwnedUserId()then state.Crossing=nil return false end
    local current=modules.Physics.GetStateAtTime(ball_state,now,boundary)
    if not current then state.Crossing=nil return false end
    local kicker=current.LastKickerUserId or state.LastBallCarrier
    if is_friendly_user(kicker)then
        state.Crossing=nil
        state.RedirectReceiver=nil state.RedirectReceiverUntil=nil state.RedirectContact=nil
        return keeper_position_step(root,goal,mouth,nil)
    end
    if config.AntiFlyingJump and not modules.Dive.IsDiveConstraintActive(root)and not modules.Tackle.IsSlideTackling()and os.clock()>=(state.KeeperNextDiveAt or 0)then
        for _,actor in ipairs(state.Actors)do
            if not actor.Friendly and is_flying_jump_actor(actor,root,mouth)then
                local dBall=(actor.Root.Position-current.Position).Magnitude
                local dRoot=Vector3.new(actor.Root.Position.X-root.Position.X,0,actor.Root.Position.Z-root.Position.Z).Magnitude
                if dBall<=14 and dRoot<=config.KeeperDiveRange+4 and (actor.Root.Position-mouth.PlanePosition):Dot(mouth.Forward)<=28 then
                    local predicted=actor.Root.Position+actor.Root.AssemblyLinearVelocity*.14
                    local direction=flat(predicted-root.Position)or mouth.Forward
                    local bodyAssist
                    if modules.DiveAssist and type(modules.DiveAssist.GetBodyAssist)=="function"then
                        local ok_b,ba=pcall(modules.DiveAssist.GetBodyAssist,root,direction,{
                            Position=actor.Root.Position,
                            Velocity=actor.Root.AssemblyLinearVelocity,
                            GroundY=mouth.BottomY
                        })
                        if ok_b and type(ba)=="table"then bodyAssist=ba end
                    end
                    if not bodyAssist and predicted.Y-root.Position.Y>2.5 then
                        local lift=math.clamp((predicted.Y-root.Position.Y)*3.2,6,18)
                        bodyAssist={InitialVerticalVelocity=modules.Dive.Constants.InitialVerticalVelocity+lift,Gravity=modules.Dive.Constants.GravityStudsPerSecondSquared}
                    end
                    return attempt_keeper_dive(direction,predicted,bodyAssist)
                end
            end
        end
    end
    local receiver=guarded("redirect prediction",likely_redirect_receiver,current,boundary,crossing,now,goal)
    local watched=state.RedirectContact
    if not receiver and config.KeeperAntiRedirect and watched and watched.Kicker==kicker
        and os.clock()<=(state.RedirectReceiverUntil or 0)then
        receiver=watched
    end
    if not receiver and config.KeeperAntiRedirect and watched and watched.Kicker==kicker
        and now>=watched.Time-.06 and now<=watched.Time+.15
        and watched.Root.Parent and(current.Position-watched.Root.Position).Magnitude<=18
        and current.Velocity.Magnitude>1 and watched.Velocity.Magnitude>1
        and current.Velocity.Unit:Dot(watched.Velocity.Unit)>.92 then
        receiver=watched
    end
    if receiver and crossing and crossing.Time-now<=.22 then
        receiver=nil
    end
    if receiver then
        state.RedirectContact=receiver
        state.RedirectReceiver=receiver.UserId
        state.RedirectReceiverUntil=os.clock()+.28
        state.DiveDirection=nil
        if not keeper_position_step(root,goal,mouth,receiver.UserId)then
            state.MoveDirection=flat(receiver.Position-root.Position)
        end
        return false
    end
    state.RedirectReceiver=nil state.RedirectReceiverUntil=nil state.RedirectContact=nil
    local reach=modules.Dive.GetDistance(local_player.Character)
    local contact=modules.Dive.Constants.SaveReachStuds or 2
    if not crossing then
        local fwd=(current.Position-mouth.PlanePosition):Dot(mouth.Forward)
        local lat=math.abs((current.Position-mouth.PlanePosition):Dot(mouth.Lateral))
        local distToKeeper=(current.Position-root.Position).Magnitude
        local towardGoal=current.Velocity:Dot(mouth.Forward)<-.1
        local inMouthY=current.Position.Y>=mouth.BottomY-.5 and current.Position.Y<=mouth.TopY+.5
        if towardGoal and fwd>-1 and fwd<=reach+10 and lat<=mouth.HalfWidth+1 and inMouthY then
            local pos,tm=modules.Physics.GetFirstBoxEntry(current,boundary,goal,now,1.5,false)
            if pos and tm then
                crossing={Position=pos,Time=tm,Box=goal,CalculatedAt=os.clock()}
            end
        end
    end
    if not crossing then return keeper_position_step(root,goal,mouth,nil)end
    if current.Velocity:Dot(mouth.Forward)>=-.1 and (current.Position-root.Position).Magnitude>reach+3 then state.Crossing=nil return false end
    local remaining=crossing.Time-modules.Clock.GetSmoothedServerTime()
    if remaining<=0 then state.Crossing=nil return false end
    local delta=crossing.Position-root.Position
    local horizontal=Vector3.new(delta.X,0,delta.Z)
    local distance=horizontal.Magnitude
    local travel=modules.Dive.GetCurveSecondsForTravel(math.clamp(distance-contact,0,reach),reach)
    local threshold=travel+config.KeeperReaction+.05+(timing and math.min(timing.Lead()*.6,.075)or 0)
    if distance>reach+contact then
        state.MoveDirection=flat(delta)
        return true
    end
    if current.Velocity.Magnitude<32 and remaining>.28 and (distance<=3.5 or distance/16<remaining-.15)then
        if distance>.75 then state.MoveDirection=flat(delta)end
        return true
    end
    if remaining>threshold then
        if distance>2 then state.MoveDirection=flat(delta)end
        return true
    end
    local position,time=crossing.Position,crossing.Time
    if os.clock()-(crossing.CalculatedAt or 0)>.06 then
        position,time=modules.Physics.GetFirstBoxEntry(current,boundary,crossing.Box,now,3.5,false)
        crossing.CalculatedAt=os.clock()
    end
    if not position or not time then
        position,time=crossing.Position,crossing.Time
    end
    crossing.Position,crossing.Time=position,time
    delta=position-root.Position
    horizontal=Vector3.new(delta.X,0,delta.Z)
    distance=horizontal.Magnitude
    remaining=time-now
    travel=modules.Dive.GetCurveSecondsForTravel(math.clamp(distance-contact,0,reach),reach)
    threshold=travel+config.KeeperReaction+.05+(timing and math.min(timing.Lead()*.6,.075)or 0)
    if distance>reach+contact or remaining>threshold then
        if distance>2 then state.MoveDirection=flat(delta)end
        return true
    end
    local ball=modules.Renderer.GetPosition()
    local direction=flat(delta)or(ball and flat(ball-root.Position))or mouth.Forward
    local assistInfo
    if modules.DiveAssist and type(modules.DiveAssist.GetAssist)=="function"then
        local ok_a,info=pcall(modules.DiveAssist.GetAssist,current,boundary,root,direction,now)
        if ok_a and type(info)=="table"then assistInfo=info end
    end
    attempt_keeper_dive(direction,position,assistInfo)
    return true
end

local function magnet_ball_velocity(owner,position)
    local now=os.clock()
    local velocity
    if state.MagnetBallOwner==owner and state.MagnetBallPosition and state.MagnetBallAt then
        local elapsed=now-state.MagnetBallAt
        if elapsed>=.03 and elapsed<=.25 then
            local observed=(position-state.MagnetBallPosition)/elapsed
            if observed.Magnitude<70 then velocity=observed end
        end
    end
    state.MagnetBallOwner=owner
    state.MagnetBallPosition=position
    state.MagnetBallAt=now
    return velocity
end

local function magnet_intercept(position,root,enemy,ball_velocity,lead)
    local carrier_velocity=enemy.Root.AssemblyLinearVelocity
    local horizontal=Vector3.new(carrier_velocity.X,0,carrier_velocity.Z)
    if horizontal.Magnitude>35 then horizontal=horizontal.Unit*35 end
    local observed=ball_velocity and Vector3.new(ball_velocity.X,0,ball_velocity.Z) or horizontal
    local velocity=horizontal*.7+observed*.3
    local local_velocity=root.AssemblyLinearVelocity
    local local_horizontal=Vector3.new(local_velocity.X,0,local_velocity.Z)
    if local_horizontal.Magnitude>35 then local_horizontal=local_horizontal.Unit*35 end
    local target=position+velocity*lead
    local future_root=root.Position+local_horizontal*lead
    return target,target-future_root
end

local function magnet_kick(owner,position,root,enemy,ball_velocity)
    if not owner or owner==local_player.UserId or is_goalkeeper()or state.MagnetStealInput
        or modules.ClientShoot.IsCharging()or modules.Pass.IsCharging()then return end
    if enemy.Character:GetAttribute("Ragdolled") or modules.DodgeAction.IsDribbling(enemy.Character)
        or modules.SlideTackle.GetSlidingUntil(enemy.Character)then return end
    local offset=position-root.Position
    local horizontal=Vector3.new(offset.X,0,offset.Z)
    local target,predicted=magnet_intercept(position,root,enemy,ball_velocity,modules.KickCore.Constants.MinimumChargeSeconds+.02)
    local predicted_horizontal=Vector3.new(predicted.X,0,predicted.Z)
    if offset.Magnitude>config.MagnetStealRange+.8 or predicted_horizontal.Magnitude>config.MagnetStealRange
        or math.abs(offset.Y)>2.25 or math.abs(predicted.Y)>2.5 then return end
    if horizontal.Magnitude>.01 and root.CFrame.LookVector:Dot(horizontal.Unit)<.55 then return end
    if predicted_horizontal.Magnitude>.01 and root.CFrame.LookVector:Dot(predicted_horizontal.Unit)<.5 then return end
    if os.clock()<(state.NextMagnetKickAt or 0)then return end
    local input=modules.Controls.CreateInput("Kick")
    state.MagnetSteal=true
    state.MagnetStealTarget=target
    state.MagnetStealAttemptAt=os.clock()
    state.MagnetStealAttemptDistance=offset.Magnitude
    guarded("magnet kick",modules.ClientShoot.HandleInputBegan,input,false)
    if modules.ClientShoot.IsCharging()then
        state.NextMagnetKickAt=os.clock()+.8
        state.MagnetStealChargedAt=os.clock()
        state.MagnetStealInput=input
        state.MagnetStealReleaseAt=os.clock()+modules.KickCore.Constants.MinimumChargeSeconds+.03
    else
        state.NextMagnetKickAt=os.clock()+.12
        state.MagnetSteal=false state.MagnetStealTarget=nil state.ShotInput=nil
    end
end

local function magnet_step()
    if not config.BallMagnet or owns_ball()or state.MagnetStealInput then
        state.MagnetDirection=nil
        return
    end
    local root=local_root()
    local position=modules.Renderer.GetPosition()
    if not root or not position or(position-root.Position).Magnitude>config.MagnetRange then
        state.MagnetDirection=nil
        return
    end
    local owner=modules.Renderer.GetOwnedUserId()
    if owner then
        local enemy
        for _,actor in ipairs(state.Actors)do
            if actor.UserId==owner then
                if actor.Friendly then state.MagnetDirection=nil return end
                enemy=actor
                break
            end
        end
        if not enemy then state.MagnetDirection=nil return end
        state.MagnetDirection=nil
        local velocity=magnet_ball_velocity(owner,position)
        local predicted=magnet_intercept(position,root,enemy,velocity,.18)
        local toward=flat(predicted-root.Position)
        if toward then state.MoveDirection=toward end
        magnet_kick(owner,position,root,enemy,velocity)
        return
    end
    local predicted=position
    if not owner and not is_goalkeeper()then
        local snapshot=fieldTracking.Read(.08)
        if not snapshot then state.MagnetDirection=nil return end
        predicted=snapshot.State.Position
    elseif not owner and state.BallState and state.Boundary then
        local now=modules.Clock.GetSmoothedServerTime()
        predicted=modules.Physics.GetStateAtTime(state.BallState,now+.08,state.Boundary).Position
    end
    local delta=Vector3.new(predicted.X-root.Position.X,0,predicted.Z-root.Position.Z)
    if math.abs(predicted.Y-root.Position.Y)>7 then return end
    if delta.Magnitude<1.5 then state.MagnetDirection=nil return end
    if not state.MagnetDirection or ready("magnet",config.MagnetCooldown)then
        state.MagnetDirection=delta.Unit
    end
    state.MoveDirection=state.MagnetDirection
end

local function restore_jersey()
    local character,applied,original=state.JerseyCharacter,state.JerseyApplied,state.JerseyOriginal
    if character and applied and applied.Parent==character and original then
        local handle=applied:FindFirstChild("Handle")
        local origHandle=original:FindFirstChild("Handle")
        if handle and handle:IsA("MeshPart") and origHandle and origHandle:IsA("MeshPart") then
            pcall(handle.ApplyMesh,handle,origHandle)
            local sa=handle:FindFirstChildOfClass("SurfaceAppearance")
            if sa then sa:Destroy()end
            local origSa=origHandle:FindFirstChildOfClass("SurfaceAppearance")
            if origSa then origSa:Clone().Parent=handle end
            handle.Color=origHandle.Color
        end
    end
    if original then original:Destroy()end
    state.JerseyCharacter=nil state.JerseyApplied=nil state.JerseyOriginal=nil state.JerseyName=nil
end

local function jersey_step()
    if not config.JerseyChanger or config.JerseySkin=="Default"then
        if state.JerseyCharacter then restore_jersey()end
        return
    end
    local character=local_player.Character
    if character~=state.JerseyCharacter and state.JerseyCharacter then restore_jersey()end
    if not character then return end
    local current=character:FindFirstChild("TeamJersey")
    local handle=current and current:FindFirstChild("Handle")
    if not current or not handle or not handle:IsA("MeshPart") then return end
    if current==state.JerseyApplied and state.JerseyName==config.JerseySkin then return end
    local ok_g,garment=pcall(modules.Jerseys.GetGarment,config.JerseySkin)
    if not ok_g or not garment or not garment:IsA("MeshPart") then return end
    if not state.JerseyOriginal or state.JerseyCharacter~=character then
        state.JerseyOriginal=current:Clone()
    end
    local color=handle.Color
    pcall(handle.ApplyMesh,handle,garment)
    local oldSa=handle:FindFirstChildOfClass("SurfaceAppearance")
    if oldSa then oldSa:Destroy()end
    local newSa=garment:FindFirstChildOfClass("SurfaceAppearance")
    if newSa then newSa:Clone().Parent=handle end
    pcall(modules.Jerseys.Paint,handle,color)
    state.JerseyCharacter=character state.JerseyApplied=current
    state.JerseyName=config.JerseySkin
end

local function automation_step()
    state.MoveDirection = nil
    if ready("jersey",.3)then guarded("jersey",jersey_step)end
    if identity and(config.NameSpoofer or config.LevelSpoofer or config.WinStreakSpoofer)
        and ready("identity",.25)then guarded("identity",identity.Step)end
    if ready("ball skin",.1) then
        local owner=modules.Renderer.GetOwnedUserId()
        local active=config.BallChanger and config.BallSkin~="Default"
            and (owns_ball() or (not owner and os.clock()-(state.LastShotAt or -math.huge)<8))
        if active then
            local ball_id=modules.Renderer.GetMatchBallId()
            if not ball_id and (modules.Practice.IsActive()or modules.Practice.IsInWing()) and modules.Renderer.GetNearestPracticeBallId then
                local root=local_root()
                if root then ball_id=modules.Renderer.GetNearestPracticeBallId(root.Position) end
            end
            if ball_id then
                if state.SkinBallId and state.SkinBallId~=ball_id then
                    state.RestoringBallSkin=true
                    pcall(modules.Renderer.SetSkin,state.SkinBallId,state.OriginalBallSkin)
                    state.RestoringBallSkin=false
                    state.SkinBallId=nil
                end
                if not state.SkinBallId then
                    state.SkinBallId=ball_id
                    state.OriginalBallSkin=modules.Renderer.GetSkinName(ball_id)
                end
                if modules.Renderer.GetSkinName(ball_id)~=config.BallSkin then
                    modules.Renderer.SetSkin(ball_id,config.BallSkin)
                end
            end
        elseif state.SkinBallId then
            state.RestoringBallSkin=true
            pcall(modules.Renderer.SetSkin,state.SkinBallId,state.OriginalBallSkin)
            state.RestoringBallSkin=false
            state.SkinBallId=nil
            state.OriginalBallSkin=nil
        end
    end
    if state.MagnetStealInput and (not config.BallMagnet or owns_ball()
        or not modules.ClientShoot.IsCharging()or os.clock()>=(state.MagnetStealReleaseAt or 0))then
        local input=state.MagnetStealInput
        if modules.ClientShoot.IsCharging()then
            local root=local_root()
            local ball=modules.Renderer.GetPosition()
            local owner=modules.Renderer.GetOwnedUserId()
            local enemy
            for _,actor in ipairs(state.Actors)do
                if actor.UserId==owner and not actor.Friendly then enemy=actor break end
            end
            local offset=root and ball and ball-root.Position
            local horizontal=offset and Vector3.new(offset.X,0,offset.Z)
            local aligned=horizontal and horizontal.Magnitude>.01
                and root.CFrame.LookVector:Dot(horizontal.Unit)>=.5
            if config.BallMagnet and enemy and not modules.DodgeAction.IsDribbling(enemy.Character)
                and not modules.SlideTackle.GetSlidingUntil(enemy.Character) and not owns_ball()and offset
                and offset.Magnitude<=config.MagnetStealRange+.4 and math.abs(offset.Y)<=2.5 and aligned then
                state.MagnetStealTarget=magnet_intercept(ball,root,enemy,nil,.04)
                state.ReleasingPerfect=true
                guarded("magnet kick release",modules.ClientShoot.HandleInputEnded,input)
                state.MagnetStealReleasedAt=os.clock()
                state.ReleasingPerfect=false
            else
                guarded("magnet kick cancel",modules.ClientShoot.CancelCharge)
            end
        end
        state.MagnetStealInput=nil state.MagnetSteal=false state.MagnetStealTarget=nil
        state.MagnetStealCooldownUntil=os.clock()+.35
    end
    if config.SpeedBoost then modules.Movement.SetMultiplier("AxisSoccerSpeed",{WalkSpeed=config.SpeedMultiplier})
    else modules.Movement.ClearMultiplier("AxisSoccerSpeed")end
    if config.AntiRagdoll and ready("ragdoll",.4)then
        modules.Movement.SuppressServerRagdoll("AxisSoccer",.8,math.huge)
        local character=local_player.Character
        if character and modules.Ragdoll.IsEnabled(character)then modules.Ragdoll.SetEnabled(character,false)end
    end
    if not can_act() then if extensions then extensions.Suspend()end return end
    local root = local_root()
    local has_ball = owns_ball()
    if state.FlickTechActive then if extensions then extensions.Suspend()end return end
    if extensions and extensions.Step(root,has_ball)then return end
    if state.FlickPending and os.clock()>state.FlickPending then
        state.FlickPending=nil state.FlickJiggleSide=nil
    end
    if state.FlickPending and state.FlickJiggleSide and state.FlickJiggleStarted then
        local elapsed=os.clock()-state.FlickJiggleStarted
        local goal=goal_for(false)
        local mouth=goal and get_mouth(goal)
        if mouth and elapsed<.42 then
            local phase=math.floor(elapsed/.14)%2==0 and -1 or 1
            state.MoveDirection=mouth.Lateral*state.FlickJiggleSide*phase
        end
    end
    if state.HadBall~=has_ball then
        state.HadBall=has_ball
        state.PossessionSince=has_ball and os.clock()or nil
    end
    if config.InfiniteStamina then
        local now=os.clock()
        local dt=state.LastStaminaAt and math.clamp(now-state.LastStaminaAt,0,.25)or 0
        state.LastStaminaAt=now
        local stamina=state.ServerStamina or 1
        local character=local_player.Character
        local root=local_root()
        local moving=root and root.AssemblyLinearVelocity.Magnitude>2
        local sprinting=character and character:GetAttribute("SprintIsSprinting")==true
            or (moving and (modules.Sprint.IsSprintButtonToggled()or modules.Sprint.IsKeyHeld()))
        if config.IgnoreCorrections then
            state.StaminaRecoverUntil=nil
            modules.Sprint.SetUnlimitedStamina("AxisSoccer",true)
        else
            if state.StaminaRecoverUntil then
                state.SprintIdleSince=state.SprintIdleSince or now
                if now-state.SprintIdleSince>=.52 then
                    stamina=math.min(1,stamina+dt/3.5)
                end
                if now>=state.StaminaRecoverUntil and stamina>=.35 then
                    state.StaminaRecoverUntil=nil
                    state.SprintIdleSince=nil
                    modules.Sprint.SetUnlimitedStamina("AxisSoccer",true)
                else
                    modules.Sprint.SetUnlimitedStamina("AxisSoccer",false)
                    if modules.Sprint.IsSprintButtonToggled()then
                        modules.Sprint.ToggleSprintButton()
                        state.OwnedSprintToggle=false
                    end
                end
            elseif sprinting and moving then
                state.SprintIdleSince=nil
                stamina=math.max(0,stamina-dt/11)
                if stamina<=.14 then
                    state.StaminaRecoverUntil=now+1.25
                    state.SprintIdleSince=now
                    modules.Sprint.SetUnlimitedStamina("AxisSoccer",false)
                    if modules.Sprint.IsSprintButtonToggled()then
                        modules.Sprint.ToggleSprintButton()
                        state.OwnedSprintToggle=false
                    end
                else
                    modules.Sprint.SetUnlimitedStamina("AxisSoccer",true)
                end
            else
                state.SprintIdleSince=state.SprintIdleSince or now
                if now-state.SprintIdleSince>=.52 then
                    stamina=math.min(1,stamina+dt/3.5)
                end
                modules.Sprint.SetUnlimitedStamina("AxisSoccer",true)
            end
        end
        state.ServerStamina=stamina
    else
        state.LastStaminaAt=nil state.SprintIdleSince=nil state.StaminaRecoverUntil=nil state.ServerStamina=1
    end
    if config.AutoSprint and not is_goalkeeper() and not state.StaminaRecoverUntil and not modules.Sprint.IsSprintButtonToggled() then
        modules.Sprint.ToggleSprintButton()
        state.OwnedSprintToggle = true
    end
    if not config.FeintDelay then state.FeintHoldUntil=nil end
    if state.FeintReleaseInput then
        if not modules.ClientShoot.IsCharging()then state.FeintReleaseInput=nil
        elseif not state.FeintHoldUntil or os.clock()>=state.FeintHoldUntil then
            local input=state.FeintReleaseInput state.FeintReleaseInput=nil
            state.ReleasingPerfect=true
            guarded("feint release",modules.ClientShoot.HandleInputEnded,input)
            state.ReleasingPerfect=false
        end
    end
    if not lateCancel.Pending()and within_shoot_range() and (config.PerfectCharge or config.UnsavableShot or state.AutoShot) and state.ShotInput and modules.ClientShoot.IsCharging() then
        if (modules.ClientShoot.GetFullChargeProgress() or 0) >= 1 then
            state.FullChargeAt = state.FullChargeAt or os.clock()
        end
        if state.FullChargeAt and os.clock() - state.FullChargeAt >= modules.KickCore.Constants.FullChargeGraceSeconds
            and(not state.FeintActive or not state.FeintHoldUntil or os.clock()>=state.FeintHoldUntil)then
            state.ReleasingPerfect = true
            modules.ClientShoot.HandleInputEnded(state.ShotInput)
            state.ReleasingPerfect = false
            state.FullChargeAt = nil
            state.AutoShot = false
        end
    elseif not modules.ClientShoot.IsCharging() then
        state.AutoShot = false
        if state.VolleyTarget and os.clock()-(state.VolleyStartedAt or 0)>.3 then
            state.VolleyTarget,state.VolleyGoal=nil,nil
        end
    else
        state.FullChargeAt = nil
        if state.AutoShot and not within_shoot_range() then
            modules.ClientShoot.CancelCharge()
            state.AutoShot = false
            state.ShotInput = nil
        end
    end
    if state.FlickVolley and not modules.ClientShoot.IsCharging() and not state.AutoShot
        and os.clock()-(state.FlickVolleyStartedAt or 0)>.3 then
        state.FlickVolley=false state.FlickShotTarget=nil state.FlickGoal=nil
    end
    if state.PassInput then
        if not has_ball or not config.AutoPass then
            modules.Pass.CancelCharge()
            state.PassInput, state.PassTarget, state.PassPoint = nil, nil, nil
        elseif os.clock() >= state.PassReleaseAt then
            modules.Pass.HandleInputEnded(state.PassInput)
            state.PassInput, state.PassTarget, state.PassPoint = nil, nil, nil
        end
    end
    if modules.ItemUse.IsEquipped() then
        if config.AutoUseItem and not modules.ItemUse.IsEquippedItemFired() and ready("item", 0.35) then
            if not modules.ItemUse.UsesZoom() or state.ItemTarget then
                if modules.ItemUse.ActivateEquipped() then  end
            end
        end
        return
    end
    if not keeper_step() and not state.FlickPending then magnet_step() end
    if config.AutoPlay and not is_goalkeeper() and root and not state.MoveDirection then
        local destination
        if has_ball then
            local goal=goal_for(false)
            destination=goal and goal.Position
        else
            local owner=modules.Renderer.GetOwnedUserId()
            local friendly=false
            for _,actor in ipairs(state.Actors)do
                if actor.UserId==owner then friendly=actor.Friendly break end
            end
            if not friendly then
                local ball=modules.Renderer.GetPosition()
                local velocity=state.BallState and state.BallState.Velocity
                destination=ball and ball+(typeof(velocity)=="Vector3" and velocity*.12 or Vector3.zero)
            end
        end
        if destination then
            local delta=Vector3.new(destination.X-root.Position.X,0,destination.Z-root.Position.Z)
            if delta.Magnitude>4 then state.MoveDirection=delta.Unit end
        end
    end
    if has_ball then
        if config.AutoPlay and not is_goalkeeper() and within_shoot_range()
            and os.clock()>=(state.CancelShotUntil or 0)
            and not modules.ClientShoot.IsCharging() and not modules.Pass.IsCharging()
            and ready("auto play shot",1.2) then
            state.ShotInput=modules.Controls.CreateInput("Kick")
            state.AutoShot=true
            modules.ClientShoot.HandleInputBegan(state.ShotInput,false)
            if not modules.ClientShoot.IsCharging() then
                state.AutoShot=false
                state.ShotInput=nil
            end
        end
        if config.AutoFlick and not is_goalkeeper() and ready("auto flick",.3)
            and not modules.ClientShoot.IsCharging() and not modules.Pass.IsCharging() then
            local nearest=enemy_near(root.Position,config.AutoFlickRange)
            if nearest then
                local toward=flat(nearest.Root.Position-root.Position)
                if toward and toward:Dot(root.CFrame.LookVector)>.45
                    and modules.Controls.IsRainbowFlickUnlocked()
                    and not modules.Controls.IsOnCooldown("RainbowFlick") then
                    if not state.NativeFlick then
                        for _,callback in ipairs(getgc(true))do
                            if type(callback)=="function" and debug.info(callback,"n")=="beginRainbowFlick"
                                and debug.info(callback,"s")=="ReplicatedStorage.Client.Gameplay.Gameplay"then
                                state.NativeFlick=callback
                                break
                            end
                        end
                    end
                    if state.NativeFlick then pcall(state.NativeFlick) end
                end
            end
        end
        if config.AutoPass and not state.FlickPending and not state.PassInput and not modules.ClientShoot.IsCharging() and not modules.Pass.IsCharging() and not modules.Dodge.IsDribbling() and ready("pass", 1.1) then
            local teammate = best_teammate(true)
            if teammate then
                state.PassTarget = teammate
                local ok_target,target=pcall(modules.AssistedPass.GetTargetPosition,teammate.Character)
                state.PassPoint=(ok_target and typeof(target)=="Vector3"and target or teammate.Root.Position)
                    +teammate.Root.AssemblyLinearVelocity*(.15+(timing and timing.Lead()or 0))
                state.PassInput = modules.Controls.CreateInput("Pass")
                state.PassReleaseAt = os.clock() + 0.3
                modules.Pass.HandleInputBegan(state.PassInput, false)
                if not modules.Pass.IsCharging()then state.PassInput,state.PassTarget,state.PassPoint=nil,nil,nil end
            end
        end
    else
        if state.FlickPending and not modules.ClientShoot.IsCharging() and not modules.Pass.IsCharging()
            and modules.Volley.IsAvailable(local_player.Character)then
            state.FlickPending=nil
            state.FlickJiggleSide=nil
            state.FlickShotTarget,state.FlickGoal=select_flick_shot()
            state.FlickVolley=state.FlickShotTarget~=nil
            state.FlickVolleyStartedAt=os.clock()
            state.ShotInput=modules.Controls.CreateInput("Kick")
            state.AutoShot=true
            modules.ClientShoot.HandleInputBegan(state.ShotInput,false)
            if not modules.ClientShoot.IsCharging()then
                state.FlickVolley=false state.FlickShotTarget=nil state.FlickGoal=nil state.AutoShot=false
            end
        end
        local volley_goal=goal_for(false)
        local volley_distance=volley_goal and (volley_goal.Position-root.Position).Magnitude or math.huge
        if (config.AutoVolley or config.AutoBicycle) and volley_distance<=(config.AutoBicycle and config.BicycleRange or config.AutoVolleyRange) and within_shoot_range()
            and not state.FlickVolley and not modules.ClientShoot.IsCharging() and not modules.Pass.IsCharging() and ready("volley", 0.5) then
            local ok_evaluation,evaluation=pcall(modules.Volley.GetEvaluation,local_player.Character)
            local humanoid=local_player.Character and local_player.Character:FindFirstChildOfClass("Humanoid")
            local available=modules.Volley.IsAvailable(local_player.Character)
            local bicycle=config.AutoBicycle and available and ok_evaluation and type(evaluation)=="table"
                and evaluation.BallGrounded==false and modules.BicycleKick.CanBicycleKick(local_player.Character,humanoid)
            if config.AutoBicycle and available and ok_evaluation and type(evaluation)=="table"
                and evaluation.BallGrounded==false and not bicycle and humanoid
                and humanoid.FloorMaterial~=Enum.Material.Air and ready("bicycle jump",.6) then
                humanoid.Jump=true
            elseif available and ok_evaluation and type(evaluation)=="table"and evaluation.BallGrounded==false
                and humanoid and humanoid.FloorMaterial~=Enum.Material.Air and ready("volley jump",.6)then
                humanoid.Jump=true
            elseif available and (config.AutoVolley or bicycle) then
                state.VolleyTarget,state.VolleyGoal=select_shot()
                if state.VolleyTarget then
                    state.VolleyStartedAt=os.clock()
                    state.ShotInput = modules.Controls.CreateInput("Kick")
                    state.AutoShot = true
                    modules.ClientShoot.HandleInputBegan(state.ShotInput, false)
                    if not modules.ClientShoot.IsCharging()then
                        state.AutoShot=false state.ShotInput=nil
                        state.VolleyTarget,state.VolleyGoal=nil,nil
                    end
                end
            end
        end
        if ((config.AutoTackle and not is_goalkeeper()) or (config.KeeperAutoTackle and is_goalkeeper()))
            and not state.MagnetStealInput and os.clock()>=(state.MagnetStealCooldownUntil or 0)
            and not modules.ClientShoot.IsCharging() and not modules.Pass.IsCharging() and not modules.Dive.IsDiveConstraintActive(root) and not modules.Tackle.IsSlideTackling() and not modules.Controls.IsOnCooldown("Tackle")and ready("tackle", .08) then
            local owner = modules.Renderer.GetOwnedUserId()
            local ball=modules.Renderer.GetPosition()
            if not (config.BallMagnet and not is_goalkeeper()and owner and ball
                and(ball-root.Position).Magnitude<=config.MagnetRange)then
                for _, actor in state.Actors do
                    if actor.UserId==owner and not actor.Friendly then
                        local direction=tackle_intercept(root,actor,not is_goalkeeper())
                        local input=direction and modules.Controls.CreateInput("Tackle")
                        if input then
                            state.AutomaticTackleDirection=direction
                            local ok,err=pcall(modules.Tackle.HandleInputBegan,input,false)
                            state.AutomaticTackleDirection=nil
                            if not ok then state.Errors["auto tackle"]=tostring(err)end
                        end
                        break
                    end
                end
            end
        end
        if config.AutoCallForPass and ready("call", config.CallInterval) then
            if modules.Call.CanCallForPass() then
                modules.Call.HandleInputBegan(modules.Controls.CreateInput("Request"), false)
                
            end
        end
    end
end

local privateEditors
local function unload()
    if feintStyles then feintStyles.Clear()end
    if not state.Alive then return end
    lateCancel.Clear(true)
    run_service:UnbindFromRenderStep("AxisIllegalSpinShot")
    if privateEditors then privateEditors.Cleanup()end
    if spinShot then spinShot.Cleanup()end
    if flickTech then flickTech.Cleanup()end
    if extensions then extensions.Cleanup()end
    if appearance then appearance.Cleanup()end
    if identity then pcall(identity.Cleanup)end
    state.Alive = false
    if state.MouseUnlockCleanup then state.MouseUnlockCleanup()state.MouseUnlockCleanup=nil end
    if state.TackleSteerCleanup then state.TackleSteerCleanup()state.TackleSteerCleanup=nil end
    if state.MobileGui then state.MobileGui:Destroy()state.MobileGui=nil end
    if library and library.FlushAutosave then pcall(function()library:FlushAutosave()end)end
    if state.SkinBallId then pcall(modules.Renderer.SetSkin,state.SkinBallId,state.OriginalBallSkin)end
    pcall(restore_jersey)
    pcall(modules.Movement.ClearMultiplier,"AxisSoccerSpeed")
    set_correction_block(false)
    tackle_constants.Distance=original_tackle_distance
    tackle_constants.StartupDashDistance=original_tackle_dash
    pcall(modules.Movement.ClearServerRagdollSuppression,"AxisSoccer")
    if player_visuals then pcall(player_visuals.Cleanup)end
    for _, connection in state.Connections do connection:Disconnect() end
    state.MoveDirection, state.DiveDirection, state.TackleDirection, state.DribbleDirection = nil, nil, nil, nil
    state.MagnetStealTarget=nil
    if state.AutoShot then pcall(modules.ClientShoot.CancelCharge) end
    if state.MagnetStealInput then pcall(modules.ClientShoot.CancelCharge) end
    if state.PassInput then pcall(modules.Pass.CancelCharge) end
    pcall(modules.Sprint.SetUnlimitedStamina, "AxisSoccer", false)
    if state.OwnedSprintToggle and modules.Sprint.IsSprintButtonToggled() then
        pcall(modules.Sprint.ToggleSprintButton)
    end
    for i = #state.Hooks, 1, -1 do
        local hook = state.Hooks[i]
        if hook[1][hook[2]] == hook[4] then hook[1][hook[2]] = hook[3] end
    end
    pcall(function() overlay:Destroy() end)
    pcall(function() world:Destroy() end)
    if library and not library.Unloaded then
        library.Unloaded = true
        pcall(function() library:Unload() end)
    end
    if env.AxisIllegalSoccer and env.AxisIllegalSoccer.State == state then env.AxisIllegalSoccer = nil end
end

local function set_config(key,value)
    if key=="SpoofLevel"or key=="SpoofWinStreak"then
        value=math.clamp(math.floor(tonumber(value)or config[key]),key=="SpoofLevel"and 1 or 0,9999)
    end
    config[key]=value
    if identity and(key=="NameSpoofer"or key=="SpoofName"or key=="LevelSpoofer"or key=="SpoofLevel"
        or key=="WinStreakSpoofer"or key=="SpoofWinStreak")then guarded("identity",identity.ConfigChanged,key)end
    if key=="JerseyChanger"and not value or key=="JerseySkin"then pcall(restore_jersey)end
    if(key=="SpinShot"and not value)or key=="SpinShotTurn"then if spinShot then spinShot.Clear()end end
    if key=="FlickTech"and not value and flickTech then flickTech.Cleanup()end
    if extensions then extensions.ConfigChanged(key,value)end
    if appearance and(key=="CustomModel"or key=="ModelPreset")then appearance.Refresh()end
    if key=="LateShotCancel"and not value then lateCancel.Clear(true)end
    if key=="TackleMode"or(key=="TackleClosest"and not value)or(key=="TackleAimbot"and not value)or(key=="AutoTackle"and not value)then
        if state.TackleSteerCleanup then state.TackleSteerCleanup()end
        state.TackleDirection=nil state.PendingTackleTarget=nil
    end
    if key=="AutoPlay" then
        local bundled={"BallMagnet","AutoDribble","AutoPass","AutoTackle","AutoSprint",
            "ShotAimbot","PerfectCharge","AutoVolley","SpeedBoost"}
        if value then
            state.AutoPlaySaved={}
            for _,name in ipairs(bundled)do
                state.AutoPlaySaved[name]=config[name]
                if ui_controls[name] then ui_controls[name]:Set(true) else config[name]=true end
            end
        elseif state.AutoPlaySaved then
            for _,name in ipairs(bundled)do
                local old=state.AutoPlaySaved[name]
                if ui_controls[name] then ui_controls[name]:Set(old) else config[name]=old end
            end
            state.AutoPlaySaved=nil
        end
    end
    if key=="FlickShot"and not value then
        state.FlickPending=nil state.FlickVolley=false state.FlickShotTarget=nil
        state.FlickGoal=nil state.FlickJiggleSide=nil
    end
    if key=="AutoPass"and not value then state.PassTarget=nil state.PassPoint=nil end
    if key=="AutoVolley"and not value then
        state.VolleyTarget,state.VolleyGoal=nil,nil
        if state.AutoShot then pcall(modules.ClientShoot.CancelCharge)state.AutoShot=false end
    end
    if key=="AutoDribble"and not value then table.clear(state.DribbleThreats) state.NextDribbleAt=nil end
    if key=="BallMagnet"and not value then state.MagnetDirection=nil state.MagnetStealTarget=nil end
    if key=="AutoGoalkeeper"and not value then
        state.DiveDirection=nil state.MoveDirection=nil
        state.KeeperPositionDirection=nil state.KeeperPositionMoving=false
    end
    if key=="KeeperAntiRedirect"and not value then
        state.RedirectContact=nil state.RedirectReceiver=nil state.RedirectReceiverUntil=nil state.RedirectPrediction=nil
    end
    if key=="KeeperAutoPosition"and not value then
        state.MoveDirection=nil state.KeeperPositionDirection=nil
        state.KeeperPositionTarget=nil state.KeeperPositionGoal=nil
        state.KeeperPositionMoving=false
    end
    if key=="CurveShot"or key=="CurveSide"or key=="FeintShot"or key=="ShotRandomizer"or key=="ShotPlacement"
        or key=="ShotBoost"or key=="ShotBoostMultiplier"then state.ShotSolution=nil state.ShotSearchAt=nil state.AdaptiveCurve=nil end
    if key=="FeintShot" and not value then
        state.FeintActive, state.FeintSide = false, nil
        state.FeintHoldUntil=nil state.FeintPrepared=nil
        if feintStyles then feintStyles.Clear()end
    end
    if key=="InfiniteStamina"then
        state.LastStaminaAt=nil state.SprintIdleSince=nil state.StaminaRecoverUntil=nil state.ServerStamina=1
        modules.Sprint.SetUnlimitedStamina("AxisSoccer",value)
    end
    if key=="IgnoreCorrections"then set_correction_block(value)end
    if key=="AntiRagdoll"and not value then modules.Movement.ClearServerRagdollSuppression("AxisSoccer")end
    if key=="SpeedBoost"and not value then modules.Movement.ClearMultiplier("AxisSoccerSpeed")end
    if (key=="GoalEffectChanger"or key=="GoalEffect")and config.GoalEffectChanger and config.GoalEffect~="Default"and modules.GoalEffects.Preload then
        pcall(modules.GoalEffects.Preload,{config.GoalEffect})
    end
    if key=="AutoSprint"and not value and state.OwnedSprintToggle then
        if modules.Sprint.IsSprintButtonToggled()then modules.Sprint.ToggleSprintButton()end
        state.OwnedSprintToggle=false
    end
end
local function build_ui()
    privateEditors=assert(loadstring(Sources.PrivateEditors))()({Config=config,State=state,Player=local_player,
        Input=input_service,Run=run_service,Modules=modules,Connect=connect,Patch=patch,CanAct=can_act,OwnsBall=owns_ball,
        Set=set_config,Goal=function()return goal_for(false)end,Mouth=get_mouth,SafeTarget=safe_shot_target,
        Target=shot_target,Solve=function(target,original)return solve_shot(target,nil,false,original)end,
        Predict=function(target)
            local result={}
            local aim,velocity,origin,_,curve=solve_shot(target,nil,false,nil)
            if not aim or not velocity or not origin then return result end
            local _,boundary=modules.Renderer.GetAuthoritativeMovementState()
            if not boundary then return result end
            local now=modules.Clock.GetSmoothedServerTime()
            local charge=modules.Shoot.GetChargeSecondsFromAlpha(1,local_player.Character)
            local spin=raw_spin(local_player.Character,velocity,nil,curve,charge)
            local ball=modules.Physics.NewState(origin,velocity,modules.Physics.BallRadius,now,spin)
            ball.LastKickerUserId=local_player.UserId
            for i=0,16 do local predicted=modules.Physics.GetStateAtTime(ball,now+i*.1,boundary)if not predicted then break end result[#result+1]=predicted.Position end
            return result
        end,
        Flick=function()
            if not state.NativeFlick then
                for _,fn in ipairs(getgc(true))do if type(fn)=="function"and debug.info(fn,"n")=="beginRainbowFlick"
                    and debug.info(fn,"s")=="ReplicatedStorage.Client.Gameplay.Gameplay"then state.NativeFlick=fn break end end
            end
            if state.NativeFlick then state.NativeFlick()return modules.RainbowFlick.GetWindingUpUntil(local_player)~=nil end
            return false
        end})
    state.PrivateEditor=privateEditors
    local ui=assert(loadstring(Sources.UI))()({Config=config,State=state,Set=set_config,Unload=unload,Connect=connect,FastUI=Sources.FastUI,FieldRules=Sources.FieldRules,Modules=modules,BuildPrivate=function(lib,win)privateEditors.BuildUI(lib,win)end,
        TriggerFlickTech=function()if flickTech then guarded("flick tech",flickTech.Begin)end end,
        CancelShot=function()
            lateCancel.Clear(false)
            state.CancelShotUntil=os.clock()+.6
            if modules.ClientShoot.IsCharging() then modules.ClientShoot.CancelCharge() end
            state.ShotInput=nil
            state.AutoShot=false
            state.FullChargeAt=nil
            state.ShotStartedWithBall=nil
        end})
    library,window,ui_controls=ui.Library,ui.Window,ui.Controls
    state.Window=window
    player_visuals=assert(loadstring(Sources.Visuals))()({Config=config,State=state,Overlay=overlay,Create=create,Chams=Sources.Chams})
end

env.AxisIllegalSoccer={
    State=state,Config=config,Unload=unload,
    Set=function(key,value)
        local control=ui_controls[key]
        if control then control:Set(value)else set_config(key,value)end
    end,
    SolveShot=solve_shot,SelectShot=select_shot,GetShotTarget=shot_target,PredictShotCrossing=predict_shot_crossing,
}

local ok, err = xpcall(function()
    build_ui()
    config.CustomModel=false
    if ui_controls.CustomModel then ui_controls.CustomModel:Set(false)end
    appearance=assert(loadstring(Sources.Appearance))()({Config=config,State=state,Connect=connect})
    identity=assert(loadstring(Sources.Identity))()({Config=config,Player=local_player,Modules=modules})
    timing=assert(loadstring(Sources.Latency))()({Config=config,State=state,Modules=modules,Player=local_player})
    feintStyles=assert(loadstring(Sources.FeintStyles))()({Config=config,State=state,Random=feint_random,Player=local_player,
        Root=local_root,Goal=function()return goal_for(false)end,Mouth=get_mouth,SafeTarget=safe_shot_target,
        Clearance=shot_clearance,Lead=function()return timing.Lead()end,
        Solve=function(target,original)
            local solution,crossing,prediction=state.ShotSolution,state.ShotCrossing,state.ShotPredictionAt
            local ok,aim=pcall(solve_shot,target,nil,false,original)
            state.ShotSolution,state.ShotCrossing,state.ShotPredictionAt=solution,crossing,prediction
            if ok then return aim end
            state.Errors["feint solve"]=tostring(aim)
        end,
        WallTarget=function(root,position)
            local geometry={}
            local map=workspace:FindFirstChild("Map")
            local lobby=workspace:FindFirstChild("Lobby")
            local practice=modules.Practice.IsActive()or modules.Practice.IsInWing()
            if map and not practice then
                local data=map:FindFirstChild("Data")
                local walls=data and data:FindFirstChild("Walls")
                local goal=goal_for(false)
                local mouth=goal and get_mouth(goal)
                if walls and mouth then
                    local best,bestDistance
                    local facing=workspace.CurrentCamera.CFrame.LookVector
                    local origin=root.Position+Vector3.new(0,1,0)
                    for _,wall in ipairs(walls:GetChildren())do
                        if wall:IsA("BasePart")then
                            local point=wall.CFrame:PointToObjectSpace(origin)
                            local size=wall.Size*.5
                            local candidate=wall.CFrame:PointToWorldSpace(Vector3.new(
                                math.clamp(point.X,-size.X,size.X),math.clamp(point.Y,-size.Y,size.Y),math.clamp(point.Z,-size.Z,size.Z)))
                            local offset=candidate-origin
                            local distance=offset.Magnitude
                            if distance>.01 and offset.Unit:Dot(facing)>.05 and(not bestDistance or distance<bestDistance)then best,bestDistance=candidate,distance end
                        end
                    end
                    if best then return best end
                end
                local boundaries=map:FindFirstChild("Boundaries")
                geometry[#geometry+1]=boundaries or map
            end
            if lobby and practice then
                local wing=lobby:FindFirstChild("Practice")
                geometry[#geometry+1]=wing and wing:FindFirstChild("Boundaries")or lobby
            end
            if #geometry==0 then return position end
            local origin=root.Position+Vector3.new(0,1,0)
            local delta=workspace.CurrentCamera.CFrame.LookVector*180
            if delta.Magnitude<1 then return position end
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Include params.FilterDescendantsInstances=geometry
            local hit=workspace:Raycast(origin,delta.Unit*math.min(delta.Magnitude+35,180),params)
            return hit and math.abs(hit.Normal.Y)<.5 and hit.Position or position
        end})
    env.AxisIllegalSoccer.FeintStyles=feintStyles
    env.AxisIllegalSoccer.Timing=timing
    set_config("InfiniteStamina",config.InfiniteStamina)
    env.AxisIllegalSoccer.Appearance=appearance
    extensions=assert(loadstring(Sources.Extensions))()({Config=config,State=state,Modules=modules,Player=local_player,FieldRules=Sources.FieldRules,
        Connect=connect,CanAct=can_act,OwnsBall=owns_ball,IsGoalkeeper=is_goalkeeper})
    env.AxisIllegalSoccer.Extensions=extensions
    flickTech=assert(loadstring(Sources.Tech))()({Config=config,State=state,Modules=modules,Player=local_player,Input=input_service,
        CanAct=can_act,OwnsBall=owns_ball,IsGoalkeeper=is_goalkeeper,Prepare=function()
            lateCancel.Clear(false)
            if extensions then extensions.Suspend()end
            state.ShotInput=nil state.AutoShot=false state.FeintActive=false state.FeintHoldUntil=nil
            state.FeintReleaseInput=nil state.FlickPending=nil state.FlickVolley=false
        end})
    env.AxisIllegalSoccer.FlickTech=flickTech
    spinShot=assert(loadstring(Sources.Spin))()({Config=config,State=state,Modules=modules,Player=local_player,
        Root=local_root,CanAct=can_act,IsGoalkeeper=is_goalkeeper,Target=function()
            if shot_redirect_enabled()or config.CurveShot or config.UnsavableShot or state.VolleyTarget
                or config.FeintShot then return shot_target()end
        end})
    env.AxisIllegalSoccer.SpinShot=spinShot
    install_hooks()
    refresh_actors()
    refresh_items()
    local pass_call=modules.Remotes.GetGroup("Ball").CallForPassEffect
    if pass_call and pass_call.OnClientEvent then
        connect(pass_call.OnClientEvent,function(caller)
            local user_id=type(caller)=="number" and caller
                or typeof(caller)=="Instance" and caller:IsA("Player") and caller.UserId
                or type(caller)=="table" and (caller.UserId or caller.userId)
            if type(user_id)=="number" and user_id~=local_player.UserId then
                state.PassCaller=user_id
                state.PassCallUntil=os.clock()+1.2
            end
        end)
    end
    connect(run_service.Heartbeat,function(dt)
        if state.Alive then
            if flickTech then guarded("flick tech",function()
                local ok,err=pcall(flickTech.Step)
                if not ok then flickTech.Cleanup()error(err,0)end
            end)end
            if not state.FlickTechActive then guarded("late shot cancel",lateCancel.Step,dt)end
        end
    end)
    local dribbleAccumulator=0
    local dribbleHadBall=false
    connect(run_service.Heartbeat,function(dt)
        if not state.Alive then return end
        if timing then timing.Update(dt)end
        local dribbleOwns=owns_ball()or modules.Renderer.GetOwnedUserId()==local_player.UserId
        if config.AutoDribble and not is_goalkeeper()and dribbleOwns and not dribbleHadBall then
            guarded("possession actors",refresh_actors)
            state.NextDribbleAt=nil dribbleAccumulator=1
        end
        dribbleHadBall=dribbleOwns
        dribbleAccumulator+=dt
        if dribbleAccumulator<(mobile_device and 1/30 or 1/60)then return end
        dribbleAccumulator=0
        if config.AutoDribble and not is_goalkeeper()and owns_ball()and can_act()and not state.FlickPending and not state.FlickTechActive then
            local root=local_root()
            if root then guarded("auto dribble",dribble_step,root)end
        end
    end)
    local accumulator = 0
    local function mark_dribble(model,active)
        if not config.AutoDribble or is_goalkeeper()or typeof(model)~="Instance" or not model:IsA("Model") or model==local_player.Character then return end
        if active==false then
            state.DribbleThreats[model]=os.clock()+(timing and timing.Window()or .15)
        else
            state.DribbleThreats[model]=true
        end
    end
    for _,signal in ipairs({modules.SlideTackle.SlidingUntilChanged,modules.ActionCharge.StateChanged})do
        if typeof(signal)=="Instance" and signal:IsA("BindableEvent") then
            connect(signal.Event,mark_dribble)
        end
    end
    connect(run_service.Heartbeat, function(dt)
        if not state.Alive then return end
        accumulator += dt
        if accumulator < 0.04 then return end
        accumulator = 0
        if ready("actors",(config.AutoDribble or(config.AutoGoalkeeper and config.KeeperAntiRedirect))and .1 or .35) then guarded("actors", refresh_actors) end
        if ready("world", 0.5) then guarded("world", refresh_items) end
        if ready("hazards", 0.3) then guarded("hazards", update_hazards) end
        if ready("target", mobile_device and .15 or .1)then
            guarded("targets", function()
                if (shot_redirect_enabled() or config.UnsavableShot or config.ShotPreview or config.FeintShot or config.CurveShot)
                    and(owns_ball()or modules.ClientShoot.IsCharging()or state.AutoShot or state.FlickVolley or state.VolleyTarget)then
                    local target,goal=select_shot()
                    if not is_goalkeeper()and(owns_ball()or modules.ClientShoot.IsCharging()or state.AutoShot or state.FlickVolley or state.VolleyTarget)then
                        target=choose_shot(target,goal)
                    end
                    if state.TargetGoal~=goal or not target or not state.ShotTarget or(target-state.ShotTarget).Magnitude>.1 then state.ShotCrossing=nil end
                    state.ShotTarget,state.TargetGoal=target,goal
                else state.ShotTarget, state.TargetGoal = nil, nil end
                state.ItemTarget = (config.ItemAimbot or config.AutoUseItem) and item_target() or nil
            end)
        end
        if ready("prediction", config.AutoGoalkeeper and config.KeeperMode~="Silent"and .04 or .1)then
            if config.KeeperMode~="Silent"or config.FlightPath or config.LandingMarker or config.BallMagnet then guarded("prediction",update_prediction)end
        end
        guarded("automation", automation_step)
    end)
    run_service:BindToRenderStep("AxisIllegalSpinShot",Enum.RenderPriority.Last.Value-10,function()
        if state.Alive and spinShot then
            local ok,err=pcall(spinShot.Step)
            if not ok then state.Errors["spin shoot"]=tostring(err)spinShot.Clear()end
        end
    end)
    local visual_elapsed=0
    connect(run_service.RenderStepped, function(dt)
        if not state.Alive then return end
        if appearance then guarded("appearance",appearance.Step)end
        visual_elapsed+=dt
        if mobile_device and visual_elapsed<1/30 then return end
        visual_elapsed=0
        guarded("visuals", render_esp)
    end)
    connect(local_player.CharacterRemoving, function()
        if feintStyles then feintStyles.Clear()end
        if spinShot then spinShot.Clear()end
        if flickTech then flickTech.Cleanup()end
        if extensions then extensions.Reset()end
        if state.TackleSteerCleanup then state.TackleSteerCleanup()end
        state.PendingTackleTarget=nil state.TackleDirection=nil
        lateCancel.Clear(false)
        state.ShotInput, state.PassInput, state.PassTarget, state.PassPoint = nil, nil, nil, nil
        state.VolleyTarget,state.VolleyGoal=nil,nil
        state.MoveDirection, state.DiveDirection, state.Crossing = nil, nil, nil
        state.KeeperCarrier, state.KeeperCarrierSince, state.KeeperInterceptedAt = nil, nil, nil
        state.KeeperPositionTarget,state.KeeperPositionGoal,state.KeeperPositionDirection=nil,nil,nil
        state.KeeperPositionMoving=false
        state.BallState, state.Boundary, state.Landing = nil, nil, nil
        state.AutoShot = false
        state.FeintCommitted, state.ShotSolution, state.DiveChoice = nil, nil, nil
        state.FeintActive, state.FeintSide, state.FeintSwitchAt = false, nil, nil
        state.FlickPending=nil state.FlickVolley=false state.FlickShotTarget=nil
        state.FlickGoal=nil state.FlickJiggleSide=nil state.PossessionSince=nil
        state.MagnetSteal=false state.MagnetStealInput=nil state.MagnetStealTarget=nil
        state.MagnetDirection=nil state.MagnetBallPosition=nil state.MagnetBallOwner=nil state.NextMagnetKickAt=nil
        state.DribbleDirection=nil state.NextDribbleAt=nil state.NextDribbleScanAt=nil table.clear(state.DribbleThreats)
        table.clear(state.Points)
    end)
end,function(message)return tostring(message)end)

if not ok then state.Errors.Startup=err unload()end

local queue=queue_on_teleport or queueonteleport or(syn and syn.queue_on_teleport)
if type(queue)=="function"and type(PrivateSource)=="string"then
    local queued=false
    connect(local_player.OnTeleport,function(status)
        if not state.Alive or queued or(status~=Enum.TeleportState.Started and status~=Enum.TeleportState.InProgress)then return end
        if library and library.FlushAutosave then pcall(library.FlushAutosave,library)end
        local code="if not game:IsLoaded()then game.Loaded:Wait()end if game.GameId~=10155360168 then return end local s="..string.format("%q",PrivateSource).." assert(loadstring(s))(s)"
        queued=pcall(queue,code)
    end)
end

]=====]
return assert(loadstring(source,"Axis Private Soccer"))(source)
