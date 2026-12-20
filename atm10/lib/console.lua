-- Shared paged controls for Operations. Rows carry actions, never executable input.
return function(UI,screen,monitor)
  local M={screen=screen}
  local stack,hits={},{}
  local function top() return stack[#stack] end
  function M.push(title,build)
    stack[#stack+1]={title=title,build=build,index=1}
  end
  function M.back()
    if #stack>1 then table.remove(stack) else M.done=true end
  end
  function M.home()
    while #stack>1 do table.remove(stack) end
  end
  function M.confirm(title,action)
    M.push(title,function(row)
      row("Cancel",M.back)
      row("Confirm  /  "..title,function() M.back();action() end)
    end)
  end
  function M.pick(title,choices,select)
    M.push(title,function(row)
      for _,choice in ipairs(choices) do
        row(choice,function() M.back();select(choice) end)
      end
    end)
  end
  function M.search(title,choices,select)
    local query=""
    M.push(title,function(row)
      local found=0
      for _,choice in ipairs(choices) do
        if choice:lower():find(query,1,true) then
          row(choice,function() M.back();select(choice) end)
          found=found+1
          if found>=128 then row("Type to narrow results");break end
        end
      end
    end)
    top().input=function(value)
      if value==false then query=query:sub(1,-2)
      elseif value then query=(query..value:lower()):sub(1,80) end
      if value~=nil then top().index=1 end
      return query
    end
  end
  function M.edit(title,initial,save,min,max)
    local numeric=type(initial)=="number"
    local buffer=tostring(initial or "")
    local function apply()
      local value=buffer
      if numeric then
        value=tonumber(buffer)
        assert(value and value%1==0 and value>=(min or 0) and value<=(max or 1e9),"Outside allowed range")
      end
      save(value)
      M.back()
    end
    M.push(title,function(row)
      row("Save"..(numeric and ("  ["..(min or 0)..".."..(max or 1e9).."]") or ""),apply)
      row("Clear",function() buffer="" end)
      if numeric then
        for _,n in ipairs({1,-1,10,-10,100,-100}) do
          row(("%+d"):format(n),function() buffer=tostring((tonumber(buffer) or 0)+n) end)
        end
      end
      row("Cancel",M.back)
    end)
    top().numeric=numeric
    top().min,top().max=min,max
    top().input=function(value)
      if value==false then buffer=buffer:sub(1,-2)
      elseif value then buffer=(buffer..value:gsub("[^ -~]","")):sub(1,128) end
      return buffer
    end
  end
  function M.draw()
    local view=top()
    local w,h=screen.getSize()
    UI.clear(screen)
    hits={}
    if w<16 or h<6 then UI.line(screen,1,"Resize or Q");return end
    local rows={}
    view.build(function(label,fn,tone) rows[#rows+1]={label,fn,tone} end)
    if #rows==0 then rows[1]={"No entries"} end
    local width=w>=62 and 16 or 0
    local pad=view.numeric and w>=22 and h>=8
    local kb=view.keyboard and h>=9 and not view.numeric
    local height=h-3-(pad and 2 or kb and 5 or 0)
    if kb then UI.keyboard(screen,hits,h-5,view.shift) end
    if pad then
      for i=0,9 do
        local size=math.floor(w/5)
        UI.button(screen,hits,1+i%5*size,h-2+math.floor(i/5),size,tostring(i),"digit"..i)
      end
    end
    view.index=math.min(#rows,math.max(1,view.index))
    local offset=math.floor((view.index-1)/height)*height
    UI.band(screen,1," IGS  /  "..view.title,colors.white,colors.blue)
    local position=("%d/%d "):format(view.index,#rows)
    local hint=M.message or (view.input and "> "..view.input():sub(-w+10).."_") or "Select  /  Back"
    UI.band(screen,2," "..hint,M.message and colors.orange or colors.cyan,colors.blue)
    if not M.message then UI.put(screen,w-#position+1,2,position,colors.lightGray,colors.blue) end
    if not view.input and os._igsAlarm and w>=25 then UI.put(screen,w-5,1,"ALARM",colors.white,colors.red) end
    if view.input and not view.numeric and h>=9 then UI.button(screen,hits,w-4,1,5,"ABC","keyboard",kb) end
    if view.numeric and view.min and view.max and view.max>view.min then
      UI.button(screen,hits,1,1,w,"Tap to set "..view.min.." - "..view.max,"slider")
    end
    if width>0 then
      for i,entry in ipairs(stack) do
        if i<=height then UI.button(screen,hits,1,i+2,width-1,entry.title,"level"..i,i==#stack) end
      end
    end
    for i=1,height do
      local item=rows[offset+i]
      if item then UI.menuRow(screen,hits,width+1,i+2,w-width,item[1],offset+i,offset+i==view.index,item[3]) end
    end
    UI.footer(screen,hits,{{"<","prev"},{">","next"},{#stack>1 and "BACK" or "EXIT","back"},{"OK","ok",true}})
    view.rows,view.height=rows,height
  end
  function M.event(event,a,x,y)
    local view=top()
    local action
    if event=="monitor_touch" and a==monitor or event=="mouse_click" and not monitor then
      action=UI.hit(hits,x,y)
    elseif view.input and (event=="char" or event=="paste") then view.input(a)
    elseif event=="key" then
      if a==keys.q and not view.input then M.done=true;return
      elseif a==keys.escape then action="back"
      elseif a==keys.backspace and view.input then view.input(false)
      elseif a==keys.backspace then action="back"
      elseif a==keys.enter then action="ok"
      elseif a==keys.up then action="up"
      elseif a==keys.down then action="down"
      elseif a==keys.left then action="prev"
      elseif a==keys.right then action="next" end
    elseif event=="mouse_scroll" and not monitor then action=a>0 and "down" or "up"
    else return false end
    M.message=nil
    if action=="keyboard" then view.keyboard=not view.keyboard
    elseif action=="shift" then view.shift=not view.shift
    elseif action=="del" then view.input(false)
    elseif action=="slider" then
      local n=math.floor(view.min+(x-1)*(view.max-view.min)/(screen.getSize()-1)+0.5)
      for i=1,#view.input() do view.input(false) end
      view.input(tostring(n))
    elseif type(action)=="table" then view.input(action.char)
    elseif type(action)=="string" and action:match("^digit") then view.input(action:sub(-1))
    elseif type(action)=="string" and action:match("^level") then
      while #stack>tonumber(action:sub(6)) do M.back() end
    elseif action=="back" then M.back()
    elseif view.rows then
      if type(action)=="number" then view.index=action;action="ok" end
      if action=="ok" then
        local item=view.rows[view.index]
        if item and item[2] then item[2]()
        elseif item then
          local width=screen.getSize()-3
          if #item[1]<=width then M.message=item[1]
          else
            M.push("Details",function(row)
              for i=1,#item[1],width do row(item[1]:sub(i,i+width-1)) end
            end)
          end
        end
      elseif action=="down" then view.index=view.index+1
      elseif action=="up" then view.index=view.index-1
      elseif action=="prev" then view.index=view.index-view.height
      elseif action=="next" then view.index=view.index+view.height end
    end
    return true
  end
  return M
end
