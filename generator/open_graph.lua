local fs_helpers = require("generator.fs_helpers")
local markdown = require("generator.markdown")
local html = require("generator.html")

local open_graph = {}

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

local function add_text(args, text, x, y, size, color, weight, kerning)
	local font_file = weight >= 700 and "Inter-Bold.ttf"
		or weight >= 600 and "Inter-SemiBold.ttf"
		or "Inter-Regular.ttf"
	args[#args + 1] = "-font"
	args[#args + 1] = shell_quote("src/assets/fonts/Inter-4.1/extras/ttf/" .. font_file)
	args[#args + 1] = "-fill"
	args[#args + 1] = shell_quote(color)
	args[#args + 1] = "-pointsize"
	args[#args + 1] = tostring(size)
	args[#args + 1] = "-kerning"
	args[#args + 1] = tostring(kerning)
	args[#args + 1] = "-annotate"
	args[#args + 1] = "+" .. x .. "+" .. y
	args[#args + 1] = shell_quote(text)
end

local function add_picture(args, image_path, variant)
	local width, height, x, y
	if variant == "project" then
		width, height, x, y = 342, 270, 124, 166
	else
		width, height, x, y = 310, 310, 780, 128
	end
	args[#args + 1] = "\\("
	args[#args + 1] = shell_quote(image_path)
	args[#args + 1] = "-resize"
	args[#args + 1] = width .. "x" .. height .. "^"
	args[#args + 1] = "-gravity"
	args[#args + 1] = "center"
	args[#args + 1] = "-extent"
	args[#args + 1] = width .. "x" .. height
	args[#args + 1] = "\\)"
	args[#args + 1] = "-gravity"
	args[#args + 1] = "northwest"
	args[#args + 1] = "-geometry"
	args[#args + 1] = "+" .. x .. "+" .. y
	args[#args + 1] = "-compose"
	args[#args + 1] = "Over"
	args[#args + 1] = "-composite"
end

local function create_image(key, title, description, image_path, variant)
	local output_path = "src/assets/open-graph/" .. key .. ".jpg"
	local has_image = image_path ~= nil
	local title_x = variant == "project" and has_image and 520 or 128
	local title_max = variant == "project" and has_image and 15 or (has_image and 20 or 28)
	local title_lines = wrap_words(title, title_max, 2)
	local description_max = variant == "project" and has_image and 34 or (has_image and 40 or 66)
	local description_lines = wrap_words(description, description_max, 4)
	local title_y = #title_lines > 1 and 228 or 268
	local description_y = title_y + (#title_lines - 1) * 64 + 78
	local args = {
		converter,
		"-background",
		shell_quote("#05070a"),
		shell_quote("src/assets/open-graph/background.svg"),
	}
	if has_image then
		add_picture(args, image_path, variant)
	end
	args[#args + 1] = "-gravity"
	args[#args + 1] = "northwest"
	add_text(args, "THE INFINITY GLITCH", 112, 52, 18, "#c5cdd6", 600, 1)
	for index, line in ipairs(title_lines) do
		add_text(args, line, title_x, title_y + (index - 1) * 64, 56, "#e8edf3", 700, -1)
	end
	for index, line in ipairs(description_lines) do
		add_text(args, line, title_x + 4, description_y + (index - 1) * 34, 22, "#a6b2bf", 400, 0)
	end
	add_text(args, "GAMES / SOFTWARE / OTHER PROJECTS", 112, 597, 14, "#758393", 600, 1)
	args[#args + 1] = "-quality"
	args[#args + 1] = "90"
	args[#args + 1] = shell_quote(output_path)

	local success, _, exit_code = os.execute(table.concat(args, " "))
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
