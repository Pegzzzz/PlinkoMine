local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg", "Uvg", "Dvg", "Tvg", "Qavg", "Qivg", "Sxvg", "Spvg", "Ocvg", "Novg", "Tg" }

function Format.num(n)
	n = tonumber(n) or 0
	if n ~= n then
		return "0"
	end
	if n < 0 then
		return "-" .. Format.num(-n)
	end
	if n == math.huge then
		return "INF"
	end
	if n < 1000 then
		return tostring(math.floor(n))
	end
	-- pick the suffix from the exponent (dividing by 1000 in a loop drifts: 1e33 came out as 999No)
	local i = math.min(#SUFFIXES, math.floor(math.log10(n) * (1 + 1e-12) / 3) + 1)
	n = n / 1000 ^ (i - 1) * (1 + 1e-12)
	if n >= 1000 then
		return string.format("%.2e", n * 1000 ^ (i - 1))
	end
	local s
	if n >= 100 then
		s = string.format("%d", math.floor(n))
	elseif n >= 10 then
		s = string.format("%.1f", math.floor(n * 10) / 10)
	else
		s = string.format("%.2f", math.floor(n * 100) / 100)
	end
	if string.find(s, ".", 1, true) then
		s = (string.gsub(s, "0+$", ""))
		s = (string.gsub(s, "%.$", ""))
	end
	return s .. SUFFIXES[i]
end

function Format.time(sec)
	sec = math.max(0, math.ceil(sec))
	if sec >= 60 then
		return string.format("%d:%02d", sec // 60, sec % 60)
	end
	return tostring(sec) .. "s"
end

return Format
