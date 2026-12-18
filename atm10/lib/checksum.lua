-- CRC32 of path, a NUL separator and exact file bytes.
return function()
  local checksumTable = {}
  for i = 0, 255 do
    local value = i
    for _ = 1, 8 do
      local mask = bit32.btest(value, 1) and 0xedb88320 or 0
      value = bit32.bxor(bit32.rshift(value, 1), mask)
    end
    checksumTable[i] = value
  end
  local function checksum(path, body)
    local crc = 0xffffffff
    local bytes = path .. "\0" .. body
    for i = 1, #bytes do
      local index = bit32.band(bit32.bxor(crc, bytes:byte(i)), 255)
      crc = bit32.bxor(bit32.rshift(crc, 8), checksumTable[index])
    end
    return bit32.bnot(crc)
  end
  return checksum
end
