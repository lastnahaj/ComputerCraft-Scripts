local M={}
local sides={top=true,bottom=true,left=true,right=true,front=true,back=true}

function M.read(path)
  if not fs.exists(path) then return nil,"Missing: "..path end
  local file=fs.open(path,"r")
  if not file then return nil,"Cannot open "..path end
  local ok,text=pcall(file.readAll)
  file.close()
  if not ok then return nil,"Cannot read "..path end
  local parsed,data=pcall(textutils.unserializeJSON,text)
  if not parsed or type(data)~="table" then return nil,"Expected a JSON object in "..path end
  return data
end

function M.amount(value)
  return type(value)=="number" and value>=0 and value<math.huge and value%1==0
end

function M.item(id)
  return type(id)=="string" and id:match("^[%w_.-]+:[%w_./-]+$")~=nil
end

function M.side(side)
  return sides[side]==true
end

return M
