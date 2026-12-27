local markdown = {}

-- Parse the simple key/value front matter used by portfolio and blog Markdown files.
function markdown.parse_front_matter(source)
	local front_matter, body = source:match("^%s*%-%-%-%s*\r?\n(.-)\r?\n%-%-%-%s*\r?\n?(.*)$")
	if not front_matter then
		return {}, source
	end

	local values = {}
	for line in front_matter:gmatch("[^\r\n]+") do
		local key, value = line:match("^%s*([%w_%-]+)%s*:%s*(.-)%s*$")
		if key then
			if key == "Tags" then
				local tags = {}
				for tag in (value .. ";"):gmatch("(.-);") do
					local trimmed_tag = tag:match("^%s*(.-)%s*$")
					if trimmed_tag ~= "" then
						tags[#tags + 1] = trimmed_tag
					end
				end
				values[key] = tags
			else
				values[key] = value
			end
		end
	end

	return values, body
end

return markdown
