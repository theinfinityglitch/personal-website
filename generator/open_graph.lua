local fs_helpers = require("generator.fs_helpers")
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

local function image_slug(slug, title, description, image_path)
	local content = "open-graph-layout-4\0"
		.. slug
		.. "\0"
		.. title
		.. "\0"
		.. description
		.. "\0"
		.. (image_path or "")
	if image_path then
		local image_file = io.open(image_path, "rb")
		if image_file then
			content = content .. image_file:read("*a")
			image_file:close()
		end
	end
	local hash = 5381
	for index = 1, #content do
		hash = (hash * 33 + content:byte(index)) % 2147483647
	end
	return slug .. "-" .. string.format("%08x", hash)
end

function open_graph.reset()
	local output_directory = "dist/assets/open-graph"
	if not fs_helpers.directory_exists(output_directory) then
		return
	end
	local _, files = fs_helpers.scan_dir(output_directory)
	for _, path in ipairs(files) do
		if path:match("%.jpg$") or path:match("%.svg$") then
			os.remove(path)
		end
	end
	open_graph.background_ready = false
end

local function ensure_background()
	if open_graph.background_ready then
		return
	end

	local output_directory = "dist/assets/open-graph"
	fs_helpers.make_directory(output_directory)
	local background_path = output_directory .. "/background.jpg"
	local command = converter
		.. " -background '#05070a' "
		.. shell_quote("generator/open_graph_background.svg")
		.. " -resize 1200x630! -quality 90 "
		.. shell_quote(background_path)
	local success, _, exit_code = os.execute(command)
	if success ~= true and success ~= 0 then
		error("Could not render Open Graph background (" .. converter .. " exit " .. tostring(exit_code) .. ")")
	end
	open_graph.background_ready = true
end

local function add_picture(args, image_path, image_variant)
	local width, height, x, y = 300, 300, 815, 161
	if image_variant == "cover" then
		width, height, x, y = 310, 246, 810, 188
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

function open_graph.generate(slug, title, description, image_path, image_variant)
	ensure_background()
	local output_directory = "dist/assets/open-graph"
	local output_name = image_slug(slug, title, description, image_path)
	local output_path = output_directory .. "/" .. output_name .. ".jpg"
	local has_image = image_path ~= nil
	local title_lines = wrap_words(title, has_image and 18 or 26, 2)
	local description_lines = wrap_words(description, has_image and 44 or 68, 3)
	local title_y = #title_lines > 1 and 260 or 304
	local description_y = title_y + (#title_lines - 1) * 70 + 78
	local args = { converter, shell_quote(output_directory .. "/background.jpg") }
	if has_image then
		add_picture(args, image_path, image_variant)
	end
	args[#args + 1] = "-gravity"
	args[#args + 1] = "northwest"

	add_text(args, "THE INFINITY GLITCH", 96, 77, 18, "#59b9f5", 600, 1)
	for index, line in ipairs(title_lines) do
		add_text(args, line, 72, title_y + (index - 1) * 70, 64, "#e8edf3", 700, -2)
	end
	for index, line in ipairs(description_lines) do
		add_text(args, line, 76, description_y + (index - 1) * 38, 23, "#a6b2bf", 400, 0)
	end
	add_text(args, "CREATING GAMES & SOFTWARE", 72, 591, 14, "#758393", 600, 1)
	args[#args + 1] = "-quality"
	args[#args + 1] = "88"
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
	return "/assets/open-graph/" .. output_name .. ".jpg"
end

function open_graph.cleanup()
	os.remove("dist/assets/open-graph/background.jpg")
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
