local html = {}

local function render(template, values)
	return (
		template:gsub("{{%s*([%w_]+)%s*}}", function(key)
			if values[key] == nil then
				error("Missing template value: " .. key)
			end
			return values[key]
		end)
	)
end

local function escape_html(value)
	return tostring(value or "")
		:gsub("&", "&amp;")
		:gsub("<", "&lt;")
		:gsub(">", "&gt;")
		:gsub('"', "&quot;")
		:gsub("'", "&#39;")
end

local void_tags = {
	area = true,
	base = true,
	br = true,
	col = true,
	embed = true,
	hr = true,
	img = true,
	input = true,
	link = true,
	meta = true,
	param = true,
	source = true,
	track = true,
	wbr = true,
}

local function html_tag(name, attributes, content)
	local keys = {}
	for key in pairs(attributes or {}) do
		keys[#keys + 1] = key
	end
	table.sort(keys)

	local parts = { "<", name }
	for _, key in ipairs(keys) do
		local value = attributes[key]
		if value == true then
			parts[#parts + 1] = " " .. key
		elseif value ~= false and value ~= nil then
			parts[#parts + 1] = " " .. key .. '="' .. escape_html(value) .. '"'
		end
	end
	if void_tags[name] then
		parts[#parts + 1] = " />"
	else
		parts[#parts + 1] = ">"
		parts[#parts + 1] = content or ""
		parts[#parts + 1] = "</" .. name .. ">"
	end
	return table.concat(parts)
end

html.render = render
html.escape = escape_html
html.tag = html_tag

return html
