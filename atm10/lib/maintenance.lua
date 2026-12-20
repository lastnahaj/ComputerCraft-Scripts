-- Operations maintenance panel. Never run downloaded code or replace a backup silently.
return function(ctx)
  local C,store=ctx.console,ctx.store
  local base="/igs-control"
  local function idle()
    assert(not os._igsServices and not next(os._igsAutomationOwners or {}),"Stop services and writers first")
  end
  local function validate()
    local manifest=assert(ctx.config.read(fs.combine(ctx.root,"lib/manifest.json")))
    local checksum=dofile(fs.combine(ctx.root,"lib/checksum.lua"))()
    local marker=fs.open(fs.combine(ctx.root,".profile"),"r")
    if marker then
      local profile=marker.readAll();marker.close()
      local profiles=dofile(fs.combine(ctx.root,"lib/profiles.lua"))
      for name in pairs(manifest) do if not profiles.includes(profile,name) then manifest[name]=nil end end
    end
    local missing={}
    for _,name in ipairs(ctx.sorted(manifest)) do
      local f=fs.open(fs.combine(ctx.root,name),"rb")
      if f then
        local data=f.readAll() or ""
        f.close()
        if checksum(name,data)~=manifest[name] then missing[#missing+1]="Changed  "..name end
      else missing[#missing+1]="Missing  "..name end
    end
    assert(manifest["launcher.lua"],"Missing manifest entries")
    C.push("Validation",function(row)
      row(#ctx.sorted(manifest).." checked  /  "..#missing.." issues")
      for _,line in ipairs(missing) do row(line) end
    end)
  end
  local function check()
    assert(http and http.get,"HTTP disabled. Import offline installer")
    local url="https://api.github.com/repos/lastnahaj/ComputerCraft-Scripts/releases/latest"
    local response=assert(http.get(url))
    local body=response.readAll()
    response.close()
    local tag=assert(textutils.unserializeJSON(body)).tag_name
    assert(type(tag)=="string" and tag:match("^v%d+%.%d+%.%d+$"),"Unknown release")
    C.message="Latest "..tag.."  /  Installed v"..ctx.registry.version
  end
  local function installers()
    C.push("Local installers",function(row)
      for _,file in ipairs(fs.list("/")) do
        if file=="igs-upgrade-v0.7.0-v0.8.0.lua" or file=="install.lua" or file=="igs-install.lua" or file:match("^igs%-offline%-v%d+%.%d+%.%d+%.lua$") then
          local path="/"..file
          row(file,function()
            C.push(file,function(option)
              for _,action in ipairs({"Install","Rollback","minimal","monitoring","automation","colony","media","pocket","connected","wizard","repair"}) do
                option(action,function()
                  C.confirm(action.." via "..file,function()
                    idle()
                    ctx.runInstaller={path,action~="Install" and action:lower() or nil}
                    C.done=true
                  end)
                end)
              end
            end)
          end)
        end
      end
      row("Import trusted installer into /")
    end)
  end
  local function jobs()
    C.push("Restock review",function(row)
      local dir="/igs-control-data/restock"
      if not fs.isDir(dir) then return end
      local found={}
      for _,file in ipairs(fs.list(dir)) do
        local key=file:gsub("%.previous$","")
        if key:match("%.json$") and not found[key] then
          found[key]=true
          local path=fs.combine(dir,key)
          local job,err=store.read(path)
          if err then row(err)
          elseif job.id then
            row(job.bridge.." / "..job.id.." x"..job.count,function()
              C.push(job.bridge,function(line)
                line(job.id.." x"..job.count)
                line("Stock before  "..job.before)
                line("Check bridge jobs and stock first")
                line("Mark reconciled",function()
                  C.confirm("Allow future requests",function()
                    idle()
                    local latest=assert(store.read(path))
                    assert(latest.time==job.time and latest.id==job.id,"Job changed. Reopen review")
                    store.write(path,{})
                    C.back()
                  end)
                end)
              end)
            end)
          end
        end
      end
    end)
  end
  return function()
    C.push("Maintenance",function(row)
      row("Installed v"..ctx.registry.version.."  /  Check latest",check)
      row("Validate program files",validate)
      row("Install or roll back",installers)
      row("Review restock jobs",jobs)
      row("Service and app errors",function()
        local events=assert(store.read("/igs-control-data/operations-log.json"))
        C.push("Recent errors",function(line)
          for i=#events,1,-1 do
            local e=events[i]
            line(os.date("!%H:%M ",e.time/1000)..e.source.."  "..e.message)
          end
        end)
      end)
      row("Free bytes  "..tostring(fs.getFreeSpace("/")))
      local function size(path)
        if not fs.isDir(path) then return math.max(500,fs.getSize(path)) end
        local bytes=500
        for _,key in ipairs(fs.list(path)) do bytes=bytes+size(fs.combine(path,key)) end
        return bytes
      end
      row("Check storage use",function()
        local result={}
        for _,suffix in ipairs({"","-data",".backup",".rollback",".stage",".offline-stage"}) do
          local path=base..suffix
          if fs.exists(path) then result[#result+1]=path.."  "..size(path).." B" end
        end
        C.push("Drive",function(line)
          for _,label in ipairs(result) do line(label) end
          line("Archive preserves files. To reclaim space,")
          line("move verified backups to another drive.")
        end)
      end)
      for _,suffix in ipairs({".backup",".rollback",".stage",".offline-stage"}) do
        local path=base..suffix
        if fs.isDir(path) then
          row("Archive  "..path,function()
            C.confirm("Move "..suffix.." aside",function()
              idle()
              local archive=path.."-"..os.epoch("utc")
              assert(not fs.exists(archive),"Archive exists")
              fs.move(path,archive)
              C.message="Saved "..archive
            end)
          end)
        end
      end
    end)
  end
end
