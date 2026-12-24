local numbers = {}

-- 40000 -> "40,000"
function numbers.thousands(n)
	local text = tostring(n)
	repeat
		local count
		text, count = text:gsub("^(%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

return numbers
