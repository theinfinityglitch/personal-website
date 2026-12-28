local markdown = {}

local list_fields = {
	Tags = true,
	Tools = true,
	Platforms = true,
	Stores = true,
}

local function trim(value)
	return value:match("^%s*(.-)%s*$")
end

local function parse_inline(text)
	local parts = {}
	local position = 1

	while position <= #text do
		local start_pos, end_pos, emphasized = text:find("_([^_]+)_", position)
		local asterisk_start, asterisk_end, asterisk_emphasized = text:find("%*([^%*]+)%*", position)
		if asterisk_start and (not start_pos or asterisk_start < start_pos) then
			start_pos, end_pos, emphasized = asterisk_start, asterisk_end, asterisk_emphasized
		end

		if not start_pos then
			parts[#parts + 1] = { type = "text", text = text:sub(position) }
			break
		end
		if start_pos > position then
			parts[#parts + 1] = { type = "text", text = text:sub(position, start_pos - 1) }
		end
		parts[#parts + 1] = { type = "emphasis", text = emphasized }
		position = end_pos + 1
	end

	return parts
end

-- Parse the small block subset used in project descriptions: paragraphs and
-- standalone Markdown images. Inline emphasis is kept as structured parts.
function markdown.parse_body(body)
	local blocks = {}
	local paragraph_lines = {}

	local function flush_paragraph()
		if #paragraph_lines > 0 then
			local text = table.concat(paragraph_lines, " ")
			blocks[#blocks + 1] = {
				type = "paragraph",
				parts = parse_inline(text),
			}
			paragraph_lines = {}
		end
	end

	for line in (body .. "\n"):gmatch("(.-)\r?\n") do
		local image_alt, image_src = line:match("^%s*!%[(.-)%]%((.-)%)%s*$")
		if image_alt then
			flush_paragraph()
			blocks[#blocks + 1] = {
				type = "image",
				alt = image_alt,
				src = image_src,
			}
		elseif trim(line) == "" then
			flush_paragraph()
		else
			paragraph_lines[#paragraph_lines + 1] = trim(line)
		end
	end
	flush_paragraph()

	return blocks
end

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
			if list_fields[key] then
				local items = {}
				for item in (value .. ";"):gmatch("(.-);") do
					local trimmed_item = item:match("^%s*(.-)%s*$")
					if trimmed_item ~= "" then
						items[#items + 1] = trimmed_item
					end
				end
				values[key] = items
			else
				values[key] = value
			end
		end
	end

	return values, body
end

-- Parse a complete Markdown document into front matter fields plus Body blocks.
function markdown.parse_document(source)
	local values, body = markdown.parse_front_matter(source)
	values.Body = markdown.parse_body(body)
	return values
end

return markdown
