-- The stream uses a shared binary tree and per-file LZ references.
local symbols={}
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
for i=1,#alphabet do symbols[alphabet:byte(i)]=i-1 end
local function readEntry(file)
  local input,limit=file[3],file[4]
  local index,bits,left=0,0,0
  local function take(count)
    while left<count do
      index=index+1
      bits=bits*64+assert(symbols[input:byte(index)],"Invalid installer data")
      left=left+6
    end
    left=left-count
    local value=bit32.rshift(bits,left)
    bits=bit32.band(bits,2^left-1)
    return value
  end
  local function symbol()
    local node=399+#tree/2
    while node>=400 do node=tree[2*(node-400)+1+take(1)] end
    return node
  end
  local output={}
  while #output<limit do
    local code=symbol()
    if code<256 then output[#output+1]=string.char(code)
    else
      assert(code<=383,"Invalid length")
      local n=symbol()-384
      assert(n>=0 and n<=14,"Invalid offset")
      local first=#output-2^n-take(n)+1
      assert(first>=1 and #output+code-253<=limit,"Invalid reference")
      for i=first,first+code-254 do output[#output+1]=assert(output[i]) end
    end
  end
  assert(index==#input and bits==0,"Trailing installer data")
  return table.concat(output)
end
