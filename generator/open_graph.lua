local fs_helpers = require("generator.fs_helpers")
local markdown = require("generator.markdown")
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

local function shell_quote(value)
	return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local converter = "magick"
local magick_available = os.execute("command -v magick >/dev/null 2>&1")
if magick_available ~= true and magick_available ~= 0 then
	converter = "convert"
end

local function text_lines(lines, x, first_y, line_height, size, color, weight, letter_spacing)
	local elements = {}
	for index, line in ipairs(lines) do
		elements[#elements + 1] = '<text x="'
			.. x
			.. '" y="'
			.. (first_y + (index - 1) * line_height)
			.. '" font-family="Inter, sans-serif" font-size="'
			.. size
			.. '" font-weight="'
			.. weight
			.. '" letter-spacing="'
			.. letter_spacing
			.. '" fill="'
			.. color
			.. '">'
			.. escape_xml(line)
			.. "</text>"
	end
	return table.concat(elements, "\n")
end

local function run_command(command, output_path)
	local success, _, exit_code = os.execute(command)
	if success ~= true and success ~= 0 then
		error(
			"Could not generate Open Graph image "
				.. output_path
				.. " ("
				.. converter
				.. " exit "
				.. tostring(exit_code)
				.. ")"
		)
	end
end

local function create_image(key, title, description, image_path, variant)
	local has_image = image_path ~= nil
	local is_project = variant == "project" and has_image
	local title_x = is_project and 520 or 128
	local title_max = is_project and 15 or (has_image and 20 or 28)
	local description_max = is_project and 34 or (has_image and 40 or 66)
	local title_lines = wrap_words(title, title_max, 2)
	local description_lines = wrap_words(description, description_max, 4)
	local title_y = #title_lines > 1 and 228 or 268
	local description_y = title_y + (#title_lines - 1) * 64 + 78
	local elements = {}

	elements[#elements + 1] = text_lines({ "THE INFINITY GLITCH" }, 112, 52, 0, 18, "#c5cdd6", 600, 1)
	elements[#elements + 1] = text_lines(title_lines, title_x, title_y, 64, 56, "#e8edf3", 700, -1)
	elements[#elements + 1] = text_lines(description_lines, title_x + 4, description_y, 34, 22, "#a6b2bf", 400, 0)
	elements[#elements + 1] = text_lines({ "GAMES / SOFTWARE / OTHER PROJECTS" }, 112, 597, 0, 14, "#758393", 600, 1)

	local background = fs_helpers.read_file("src/assets/open-graph/background.svg")
	local complete_svg = background:gsub("</svg>%s*$", table.concat(elements, "\n") .. "\n</svg>")
	local temporary_svg = "src/assets/open-graph/." .. key .. ".svg"
	local temporary_jpg = "src/assets/open-graph/." .. key .. "-base.jpg"
	local output_path = "src/assets/open-graph/" .. key .. ".jpg"
	fs_helpers.write_file(temporary_svg, complete_svg)
	local command = converter
		.. " -background '#05070a' "
		.. shell_quote(temporary_svg)
		.. " -quality 90 "
		.. shell_quote(has_image and temporary_jpg or output_path)
	run_command(command, output_path)
	os.remove(temporary_svg)
	if has_image then
		local width, height, x, y = 310, 310, 780, 148
		if is_project then
			width, height, x, y = 342, 270, 124, 166
		end
		local args = {
			converter,
			shell_quote(temporary_jpg),
			"\\(",
			shell_quote(image_path),
			"-resize",
			width .. "x" .. height .. "^",
			"-gravity",
			"center",
			"-extent",
			width .. "x" .. height,
			"\\)",
			"-gravity",
			"northwest",
			"-geometry",
			"+" .. x .. "+" .. y,
			"-compose",
			"Over",
			"-composite",
			"-quality",
			"90",
			shell_quote(output_path),
		}
		run_command(table.concat(args, " "), output_path)
		os.remove(temporary_jpg)
	end
	print("Generated " .. output_path)
end

local function project_cover(slug, data)
	if not data.Cover or data.Cover == "" or data.Cover:match("^/") or data.Cover:match("^https?://") then
		return nil
	end
	local path = "portfolio/" .. slug .. "/" .. data.Cover
	local file = io.open(path, "rb")
	if file then
		file:close()
		return path
	end
	return nil
end

function open_graph.image_url(site_url, key)
	return site_url .. "/assets/open-graph/" .. key .. ".jpg"
end

function open_graph.generate_site_images()
	local pages = {
		{
			key = "home",
			title = "Antonio Alan",
			description = "Just a 18yo creating games and software for fun.",
			image = "src/assets/me.jpg",
			variant = "home",
		},
		{ key = "blog", title = "Blog", description = "Where I post stuff" },
		{ key = "portfolio", title = "Portfolio", description = "Stuff that I made" },
		{ key = "about", title = "About", description = "About me" },
		{ key = "contact", title = "Contact", description = "Ways to contact me" },
		{ key = "not-found", title = "Page not found", description = "404 - Page not found" },
	}
	for _, page in ipairs(pages) do
		create_image(page.key, page.title, page.description, page.image, page.variant)
	end

	local _, files = fs_helpers.scan_dir("portfolio")
	table.sort(files)
	for _, path in ipairs(files) do
		local slug = path:match("^portfolio/([^/]+)/project%.md$")
		if slug then
			local data = markdown.parse_document(fs_helpers.read_file(path))
			create_image(
				"project-" .. slug,
				data.Title or slug,
				data.Description or data.Title or slug,
				project_cover(slug, data),
				"project"
			)
		end
	end
end

function open_graph.meta_tags(url, title, description, image, image_alt)
	image_alt = image_alt or title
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
		html.tag("meta", { property = "og:image:alt", content = image_alt }),
		html.tag("meta", { name = "twitter:card", content = "summary_large_image" }),
		html.tag("meta", { name = "twitter:title", content = title }),
		html.tag("meta", { name = "twitter:description", content = description }),
		html.tag("meta", { name = "twitter:image", content = image }),
	}
	return table.concat(tags, "\n  ")
end

return open_graph
