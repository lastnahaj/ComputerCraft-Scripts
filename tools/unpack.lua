-- Printable LZ stream. A doubled tilde represents one literal tilde.
local function readEntry(file)
  local data,position,body=file[3],1,""
  while true do
    local i=data:find("~",position,true)
    if not i then return body..data:sub(position) end
    body=body..data:sub(position,i-1)
    if data:sub(i+1,i+1)=="~" then
      body=body.."~"
      position=i+2
    else
      local a,b,n=data:byte(i+1,i+3)
      local distance=(a-33)*93+b-32
      local size=n-28
      assert(distance>=size and size>=5 and distance<=#body,"Invalid installer reference")
      body=body..body:sub(#body-distance+1,#body-distance+size)
      position=i+4
    end
    assert(#body<=file[4],"Oversized entry")
  end
end
