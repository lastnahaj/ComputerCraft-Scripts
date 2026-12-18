-- Edit drafts in memory. Existing service settings change only on explicit save.
return function(ctx)
  local C,store=ctx.console,ctx.store
  local links={peripheral=true,bridge=true,relay=true,colony=true,source=true,output=true,orb=true,monitor=true}
  local limits={retain={2,720},batch={1,1024},minimum={1,1e9},slot={1,1e6},limit={1,1e6}}
  local choices={side={"top","bottom","left","right","front","back"},severity={"info","warning","critical"}}
  local function same(a,b)
    if type(a)~="table" or type(b)~="table" then return a==b end
    for key,value in pairs(a) do if not same(value,b[key]) then return false end end
    for key in pairs(b) do if a[key]==nil then return false end end
    return true
  end
  local function editModule(entry)
    local id=entry[1]
    local path="/igs-control-data/"..entry[3]
    local existing=fs.exists(path) or fs.exists(path..".previous")
    local function load()
      if existing then return assert(store.read(path)) end
      return assert(ctx.config.read(fs.combine(ctx.root,entry[2])))
    end
    local original=load()
    local draft=load()
    if id=="history" and draft.retain==nil then draft.retain=120 end
    if id=="alerts" then
      if draft.chat and draft.chat.recovery==nil then draft.chat.recovery=false end
      for _,rule in ipairs(draft.rules or {}) do
        rule.severity=rule.severity or (rule.kind=="scada" and "critical" or "warning")
      end
    end
    local function save()
      assert(not os._igsServices and not next(os._igsAutomationOwners or {}),"Stop services and writers first")
      assert(existing==(fs.exists(path) or fs.exists(path..".previous"))
        and same(load(),original),"Settings changed. Reopen editor")
      if id=="alerts" then
        local labels={}
        for _,rule in ipairs(draft.rules) do
          assert(rule.label~="" and #rule.label<=48 and not labels[rule.label],"Use unique alert labels")
          labels[rule.label]=true
          if rule.item then assert(ctx.config.item(rule.item),"Invalid item ID") end
        end
      end
      store.write(path,draft)
      C.back()
      C.message="Saved "..entry[3]
    end
    local function fields(title,object)
      C.push(title,function(row)
        if object==draft then
          row(existing and "Save changes" or "Create from template",function()
            C.confirm(draft.enabled and "Save ENABLED "..id or "Save "..id,save)
          end)
        end
        if id=="restock" and object==draft.targets then
          row("+ Item target",function()
            C.edit("Registry ID","",function(item)
              assert(ctx.config.item(item) and not object[item],"Use a new registry ID")
              assert(#ctx.sorted(object)<128,"Target limit reached")
              object[item]=0
            end)
          end)
        end
        for _,key in ipairs(ctx.sorted(object)) do
          local value=object[key]
          local kind=type(value)
          local label=tostring(key)
          if kind=="table" then
            row(label.."  /  "..(value.label or value.id or "Open"),function() fields(label,value) end)
          elseif kind=="boolean" then
            row(label.."  "..(value and "ON" or "OFF"),function()
              if key=="enabled" and not value then
                C.confirm("Enable "..title,function() object[key]=true end)
              else object[key]=not value end
            end)
          else
            row(label.."  "..tostring(value),function()
              local function set(new) object[key]=new end
              if choices[key] then C.pick(label,choices[key],set)
              elseif links[key] and kind=="string" then
                local options={"Type name"}
                if key=="monitor" then options[2]="Terminal" end
                for _,d in ipairs(ctx.scan()) do
                  if key~="monitor" or d.types.monitor then options[#options+1]=d.name end
                end
                C.pick(label,options,function(option)
                  if option=="Type name" then C.edit(label,value,set)
                  else set(option=="Terminal" and "" or option) end
                end)
              else C.edit(label,value,set,table.unpack(limits[key] or {})) end
            end)
          end
        end
      end)
    end
    fields(id,draft)
  end
  return function()
    C.push("Module settings",function(row)
      for _,entry in ipairs(ctx.templates) do
        local saved=fs.exists("/igs-control-data/"..entry[3])
        row(entry[1]..(saved and "  /  Edit" or "  /  Set up"),function() editModule(entry) end)
      end
    end)
  end
end
