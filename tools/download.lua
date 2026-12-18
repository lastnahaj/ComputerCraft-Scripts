local base="https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/"..revision.."/atm10/"
local function readEntry(file)
  local response,err=http.get(base..file[1],nil,true)
  if not response then error("Download failed for "..file[1]..": "..tostring(err),0) end
  local status=response.getResponseCode()
  local ok,body=pcall(response.readAll)
  response.close()
  assert(status==200 and ok and type(body)=="string","Download failed: "..file[1])
  return body
end
