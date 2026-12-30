local fs_helpers = require("generator.fs_helpers")
local html = require("generator.html")

local open_graph = {}

local function escape_xml(value)
	return tostring(value or "")
		:gsub("&", "&amp;")
		:gsub("<", "&lt;")
		:gsub(">", "&gt;")
		:gsub('"', "&quot;")
		:gsub("'", "&apos;")
end

local function wrap_words(value, max_length, max_lines)
	local lines = {}
	local line = ""
	local truncated = false
	for word in tostring(value or ""):gmatch("%S+") do
		if line ~= "" and #line + #word + 1 > max_length then
			lines[#lines + 1] = line
			if #lines == max_lines then
				truncated = true
				break
			end
			line = word
		else
			line = line == "" and word or line .. " " .. word
		end
	end
	if line ~= "" and #lines < max_lines then
		lines[#lines + 1] = line
	end
	if truncated and #lines > 0 then
		lines[#lines] = lines[#lines] .. "…"
	end
	return lines
end

local function svg_text_lines(lines, x, start_y, line_height, class_name)
	local elements = {}
	for index, line in ipairs(lines) do
		elements[#elements + 1] = '<text class="' .. class_name .. '" x="' .. x .. '" y="'
			.. (start_y + (index - 1) * line_height) .. '">' .. escape_xml(line) .. "</text>"
	end
	return table.concat(elements, "\n")
end

local function shell_quote(value)
	return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

function open_graph.generate(slug, title, description)
	local output_directory = "dist/assets/open-graph"
	fs_helpers.make_directory(output_directory)
	local svg_path = output_directory .. "/" .. slug .. ".svg"
	local image_path = output_directory .. "/" .. slug .. ".jpg"
	local title_lines = wrap_words(title, 26, 2)
	local description_lines = wrap_words(description, 68, 3)
	local title_y = #title_lines > 1 and 274 or 320
	local description_y = title_y + (#title_lines - 1) * 78 + 82
	local svg = table.concat({
		'<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" viewBox="0 0 1200 630">',
		"  <defs>",
		'    <linearGradient id="background" x1="0" y1="0" x2="1" y2="1">',
		'      <stop offset="0" stop-color="#0b1119"/>',
		'      <stop offset="1" stop-color="#05070a"/>',
		"    </linearGradient>",
		'    <radialGradient id="glow">',
		'      <stop offset="0" stop-color="#00a5ff" stop-opacity=".24"/>',
		'      <stop offset="1" stop-color="#00a5ff" stop-opacity="0"/>',
		"    </radialGradient>",
		"  </defs>",
		'  <rect width="1200" height="630" fill="url(#background)"/>',
		'  <ellipse cx="1080" cy="40" rx="470" ry="420" fill="url(#glow)"/>',
		'  <path d="M0 530H1200M910 0V630" stroke="#19232e" stroke-width="1"/>',
		'  <rect x="72" y="66" width="5" height="34" rx="2.5" fill="#00a5ff"/>',
		'  <text x="96" y="91" class="brand">THE INFINITY GLITCH</text>',
		'  <rect x="72" y="564" width="1056" height="1" fill="#19232e"/>',
		'  <text x="72" y="601" class="domain">THEINFINITYGLITCH.DEV</text>',
		'  <text x="1128" y="601" class="domain" text-anchor="end">CREATING GAMES &amp; SOFTWARE</text>',
		'  <style>',
		'    text { font-family: "Inter Variable", Inter, sans-serif; }',
		'    .brand { fill: #59b9f5; font-size: 18px; font-weight: 650; letter-spacing: 4px; }',
		'    .title { fill: #e8edf3; font-size: 68px; font-weight: 720; letter-spacing: -2px; }',
		'    .description { fill: #a6b2bf; font-size: 25px; font-weight: 400; }',
		'    .domain { fill: #758393; font-size: 14px; font-weight: 600; letter-spacing: 2px; }',
		"  </style>",
		svg_text_lines(title_lines, 72, title_y, 78, "title"),
		svg_text_lines(description_lines, 76, description_y, 39, "description"),
		"</svg>",
	}, "\n")
	fs_helpers.write_file(svg_path, svg)

	local converter = "magick"
	local magick_available = os.execute("command -v magick >/dev/null 2>&1")
	if magick_available ~= true and magick_available ~= 0 then
		converter = "convert"
	end
	local command = converter .. " -background '#05070a' " .. shell_quote(svg_path) .. " -strip -quality 88 "
		.. shell_quote(image_path)
	local success, _, exit_code = os.execute(command)
	if success ~= true and success ~= 0 then
		error("Could not generate Open Graph image " .. image_path .. " (" .. converter .. " exit " .. tostring(exit_code) .. ")")
	end

	return "/assets/open-graph/" .. slug .. ".jpg"
end

function open_graph.meta_tags(url, title, description, image)
	local tags = {
		html.tag("meta", { property = "og:type", content = "website" }),
		html.tag("meta", { property = "og:site_name", content = "The Infinity Glitch" }),
		html.tag("meta", { property = "og:title", content = title }),
		html.tag("meta", { property = "og:description", content = description }),
		html.tag("meta", { property = "og:url", content = url }),
		html.tag("meta", { property = "og:image", content = image }),
		html.tag("meta", { property = "og:image:type", content = "image/jpeg" }),
		html.tag("meta", { property = "og:image:width", content = "1200" }),
		html.tag("meta", { property = "og:image:height", content = "630" }),
		html.tag("meta", { property = "og:image:alt", content = title }),
		html.tag("meta", { name = "twitter:card", content = "summary_large_image" }),
		html.tag("meta", { name = "twitter:title", content = title }),
		html.tag("meta", { name = "twitter:description", content = description }),
		html.tag("meta", { name = "twitter:image", content = image }),
	}
	return table.concat(tags, "\n  ")
end

return open_graph
