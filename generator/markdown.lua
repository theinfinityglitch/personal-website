local markdown = {}

local list_fields = {
	Tags = true,
	Tools = true,
	Platforms = true,
	Stores = true,
	Source = true,
}

local function trim(value)
	return value:match("^%s*(.-)%s*$")
end

local function parse_inline(text)
	local parts = {}
	local position = 1

	while position <= #text do
		local start_pos, end_pos, emphasized = text:find("_([^_]+)_", position)
		local part_type = "emphasis"
		local link_text, link_url
		local asterisk_start, asterisk_end, asterisk_emphasized = text:find("%*([^%*]+)%*", position)
		if asterisk_start and (not start_pos or asterisk_start < start_pos) then
			start_pos, end_pos, emphasized = asterisk_start, asterisk_end, asterisk_emphasized
			part_type = "emphasis"
		end
		local bold_start, bold_end, bold_text = text:find("%*%*(.-)%*%*", position)
		if bold_start and (not start_pos or bold_start < start_pos) then
			start_pos, end_pos, emphasized = bold_start, bold_end, bold_text
			part_type = "strong"
		end
		local link_start, link_end, parsed_link_text, parsed_link_url = text:find("%[([^%]]+)%]%(([^%)]+)%)", position)
		if link_start and (not start_pos or link_start < start_pos) then
			start_pos, end_pos = link_start, link_end
			link_text, link_url = parsed_link_text, parsed_link_url
			part_type = "link"
		end

		if not start_pos then
			parts[#parts + 1] = { type = "text", text = text:sub(position) }
			break
		end
		if start_pos > position then
			parts[#parts + 1] = { type = "text", text = text:sub(position, start_pos - 1) }
		end
		if part_type == "link" then
			parts[#parts + 1] = { type = "link", text = link_text, href = link_url }
		elseif part_type == "strong" then
			parts[#parts + 1] = { type = "strong", text = emphasized }
		else
			parts[#parts + 1] = { type = "emphasis", text = emphasized }
		end
		position = end_pos + 1
	end

	return parts
end

local function youtube_id(url)
	return url:match("youtu%.be/([%w_-]+)")
		or url:match("youtube%.com/embed/([%w_-]+)")
		or url:match("youtube%.com/watch%?v=([%w_-]+)")
		or url:match("youtube%.com/watch%?[^%s]-&v=([%w_-]+)")
end

-- Parse the small block subset used in project descriptions: paragraphs and
-- standalone Markdown images and YouTube URLs. Inline formatting is structured.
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
		local trimmed_line = trim(line)
		local video_caption, explicit_video_url = trimmed_line:match("^@%[(.-)%]%((.-)%)$")
		local video_url = explicit_video_url or trimmed_line
		local video_id = youtube_id(video_url)
		local image_alt, image_src = line:match("^%s*!%[(.-)%]%((.-)%)%s*$")
		if video_id then
			flush_paragraph()
			blocks[#blocks + 1] = {
				type = "youtube",
				id = video_id,
				url = video_url,
				caption = video_caption or "",
			}
		elseif image_alt then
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
