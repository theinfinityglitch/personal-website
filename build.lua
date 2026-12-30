-- A tiny, dependency-free static site generator

local fs_helpers = require("generator.fs_helpers")
local markdown = require("generator.markdown")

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

local function is_safe_link(href)
	local lower_href = href:lower()
	return lower_href:match("^https?://")
		or lower_href:match("^mailto:")
		or href:match("^/")
		or href:match("^#")
		or href:match("^%./")
		or href:match("^%.%./")
end

local function project_asset_url(slug, path)
	if path:match("^/") or path:match("^https?://") then
		return path
	end

	return "/assets/portfolio/" .. slug .. "/" .. path:gsub("^assets/", "")
end

local metadata_icons = {
	["godot engine"] = "godotengine",
	["windows"] = "windows11",
	["windows 11"] = "windows11",
	["linux"] = "linux",
	["itch.io"] = "itchdotio",
	["github.com"] = "github",
	["github"] = "github",
	["dotnet"] = "dotnet",
	["löve2d"] = "love",
	["zig"] = "zig",
	["lua"] = "lua",
	["html 5"] = "html",
	["javascript"] = "javascript",
	["css"] = "css",
	["c#"] = "csharp",
}

local function metadata_icon(value)
	local icon = metadata_icons[value:lower()]
	if not icon then
		return ""
	end
	return '<span class="project-meta-icon icon-' .. icon .. '" aria-hidden="true"></span>'
end

local function render_metadata_section(label, items, kind)
	if not items or #items == 0 then
		return ""
	end

	local rows = {}
	for _, item in ipairs(items) do
		if kind == "stores" or kind == "source" then
			local host = item:match("^https?://([^/]+)") or item
			local store_name = host:gsub("^www%.", "")
			if store_name:find("itch%.io") then
				store_name = "Itch.io"
			elseif store_name == "github.com" then
				store_name = "GitHub"
			end
			local icon = metadata_icon(store_name)
			rows[#rows + 1] = '<li class="project-store-item"><a class="project-store-link" href="'
				.. escape_html(item)
				.. '">'
				.. icon
				.. escape_html(store_name)
				.. "</a></li>"
		else
			local icon = kind == "tags" and "" or metadata_icon(item)
			rows[#rows + 1] = "<li>" .. icon .. "<span>" .. escape_html(item) .. "</span></li>"
		end
	end

	local list_class = kind == "tags" and "project-tags" or "project-meta-list"
	return '<section class="project-meta-section"><h3>'
		.. escape_html(label)
		.. '</h3><ul class="'
		.. list_class
		.. '" aria-label="'
		.. escape_html(label)
		.. '">'
		.. table.concat(rows)
		.. "</ul></section>"
end

local function render_project_metadata(data)
	return render_metadata_section("Categories", data.Tags, "tags")
		.. render_metadata_section("Tools", data.Tools, "tools")
		.. render_metadata_section("Platforms", data.Platforms, "platforms")
		.. render_metadata_section("Available at", data.Stores, "stores")
		.. render_metadata_section("Source code", data.Source, "source")
end

local project_card_template = fs_helpers.read_file("src/components/project_card.html")

local function render_project_card(slug, data)
	local title = data.Title or slug
	local cover = '<div class="project-card-placeholder" aria-hidden="true"><span>Project</span></div>'
	if data.Cover and data.Cover ~= "" then
		cover = '<img class="project-card-cover" src="'
			.. escape_html(project_asset_url(slug, data.Cover))
			.. '" alt="" loading="lazy" />'
	end

	local tags = ""
	if data.Tags and #data.Tags > 0 then
		local tag_items = {}
		for _, tag in ipairs(data.Tags) do
			tag_items[#tag_items + 1] = "<li><span>" .. escape_html(tag) .. "</span></li>"
		end
		tags = '<ul class="project-tags" aria-label="Project categories">' .. table.concat(tag_items) .. "</ul>"
	end
	local status = ""
	if data.Status and data.Status ~= "" then
		status = '<span class="project-status project-card-status">' .. escape_html(data.Status) .. "</span>"
	end

	return render(project_card_template, {
		url = "/portfolio/" .. slug .. "/",
		cover = cover,
		title = escape_html(title),
		description = escape_html(data.Description or ""),
		status = status,
		tags = tags,
	})
end

local function render_project_body(blocks, slug, title)
	local html = {}
	for _, block in ipairs(blocks or {}) do
		if block.type == "paragraph" then
			local parts = {}
			for _, part in ipairs(block.parts or {}) do
				if part.type == "emphasis" then
					parts[#parts + 1] = "<em>" .. escape_html(part.text) .. "</em>"
				elseif part.type == "strong" then
					parts[#parts + 1] = "<strong>" .. escape_html(part.text) .. "</strong>"
				elseif part.type == "link" and is_safe_link(part.href) then
					parts[#parts + 1] = '<a href="'
						.. escape_html(part.href)
						.. '">'
						.. escape_html(part.text)
						.. "</a>"
				else
					parts[#parts + 1] = escape_html(part.text)
				end
			end
			html[#html + 1] = "<p>" .. table.concat(parts) .. "</p>"
		elseif block.type == "image" then
			html[#html + 1] = '<figure class="project-body-image"><img src="'
				.. escape_html(project_asset_url(slug, block.src))
				.. '" alt="'
				.. escape_html(block.alt)
				.. '" loading="lazy" />'
				.. (block.alt ~= "" and "<figcaption>" .. escape_html(block.alt) .. "</figcaption>" or "")
				.. "</figure>"
		elseif block.type == "youtube" then
			local video_url = escape_html(block.url)
			html[#html + 1] = '<figure class="project-body-video"><div class="project-video-frame"><iframe'
				.. ' src="https://www.youtube-nocookie.com/embed/'
				.. escape_html(block.id)
				.. '" title="'
				.. escape_html(title)
				.. ' video on YouTube" loading="lazy"'
				.. ' referrerpolicy="strict-origin-when-cross-origin"'
				.. ' allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"'
				.. " allowfullscreen></iframe></div><figcaption>"
				.. (block.caption ~= "" and escape_html(block.caption) .. " - " or "")
				.. '<a href="'
				.. video_url
				.. '">Watch on YouTube</a></figcaption></figure>'
		end
	end
	return table.concat(html, "\n")
end

local function render_project_gallery(slug, title)
	local gallery_directory = "portfolio/" .. slug .. "/assets/gallery"
	if not fs_helpers.directory_exists(gallery_directory) then
		return ""
	end

	local _, files = fs_helpers.scan_dir(gallery_directory)
	table.sort(files)
	local images = {}
	local image_extensions = { png = true, jpg = true, jpeg = true, gif = true, webp = true, avif = true }
	for _, path in ipairs(files) do
		local extension = path:match("%.([^%.]+)$")
		if extension and image_extensions[extension:lower()] then
			local filename = path:match("([^/]+)$"):gsub("%.[^.]+$", "")
			local project_prefix = slug .. "_"
			if filename:sub(1, #project_prefix):lower() == project_prefix:lower() then
				filename = filename:sub(#project_prefix + 1)
			end
			filename = filename:gsub("_", " ")
			local caption = filename:sub(1, 1):upper() .. filename:sub(2)
			local image_url = escape_html(project_asset_url(slug, path:sub(#("portfolio/" .. slug .. "/") + 1)))
			local alt = escape_html(title .. " — " .. caption)
			images[#images + 1] = '<figure class="project-gallery-item"><a href="'
				.. image_url
				.. '" aria-label="Open full-size image: '
				.. alt
				.. '"><img src="'
				.. image_url
				.. '" alt="'
				.. alt
				.. '" loading="lazy" /></a><figcaption>'
				.. escape_html(caption)
				.. "</figcaption></figure>"
		end
	end

	if #images == 0 then
		return ""
	end

	return '<section class="project-gallery" aria-label="Project screenshots"><div class="project-gallery-grid" role="region" tabindex="0" aria-label="Scrollable project screenshots">'
		.. table.concat(images, "\n")
		.. "</div></section>"
end

local function render_project_cards()
	local cards = {}
	local _, files = fs_helpers.scan_dir("portfolio")
	table.sort(files)
	for _, path in ipairs(files) do
		local slug = path:match("^portfolio/([^/]+)/project%.md$")
		if slug then
			local source = fs_helpers.read_file(path)
			local values = markdown.parse_document(source)

			cards[#cards + 1] = render_project_card(slug, values)
		end
	end
	return table.concat(cards, "\n")
end

local function render_project_page(slug, data)
	local title = data.Title or slug
	local cover = ""
	if data.Cover and data.Cover ~= "" then
		cover = '<img class="project-page-cover" src="'
			.. escape_html(project_asset_url(slug, data.Cover))
			.. '" alt="'
			.. escape_html(title)
			.. ' cover image" />'
	end
	local status = ""
	if data.Status and data.Status ~= "" then
		status = '<p class="project-status project-info-status"><span class="project-status-label">Status</span><span class="project-status-value">'
			.. escape_html(data.Status)
			.. "</span></p>"
	end

	local content = render(fs_helpers.read_file("src/pages/project.html"), {
		project_title = escape_html(title),
		project_description = escape_html(data.Description or ""),
		project_cover = cover,
		project_status = status,
		project_metadata = render_project_metadata(data),
		project_gallery = render_project_gallery(slug, title),
		project_body = render_project_body(data.Body, slug, title),
	})
	return content, title
end

local layout = fs_helpers.read_file("src/templates/layout.html")
local header = fs_helpers.read_file("src/components/header.html")
local footer = fs_helpers.read_file("src/components/footer.html")

local pages = {
	{
		path = "404.html",
		source = "src/pages/404.html",
		title = "Page not found",
		description = "404 - Page not found",
	},
	{
		path = "index.html",
		source = "src/pages/home.html",
		title = "Home",
		description = "Creating stuff",
		css = "/assets/home/style.css",
	},
	{ path = "blog/index.html", source = "src/pages/blog.html", title = "Blog", description = "Where I post stuff" },
	{
		path = "portfolio/index.html",
		source = "src/pages/portfolio.html",
		title = "Portfolio",
		description = "Stuff that I made",
		css = "/assets/portfolio/style.css",
	},
	{ path = "about/index.html", source = "src/pages/about.html", title = "About", description = "About me" },
	{
		path = "contact/index.html",
		source = "src/pages/contact.html",
		title = "Contact",
		description = "Ways to contact me",
	},
}

for _, page in ipairs(pages) do
	local content = fs_helpers.read_file(page.source)
	if page.path == "portfolio/index.html" then
		content = render(content, { projects = render_project_cards() })
	end
	local html = render(layout, {
		title = page.title,
		description = page.description,
		page_css = page.css and '<link rel="stylesheet" href="' .. page.css .. '" />' or "",
		header = header,
		content = content,
		footer = footer,
	})
	local output_path = "dist/" .. page.path
	local directory = output_path:match("^(.*)/[^/]+$")
	if directory then
		fs_helpers.make_directory(directory)
	end
	fs_helpers.write_file(output_path, html)
	print("Built " .. output_path)
end

local _, project_files = fs_helpers.scan_dir("portfolio")
table.sort(project_files)
for _, path in ipairs(project_files) do
	local slug = path:match("^portfolio/([^/]+)/project%.md$")
	if slug then
		local source = fs_helpers.read_file(path)
		local data = markdown.parse_document(source)
		local content, title = render_project_page(slug, data)
		local html = render(layout, {
			title = title,
			description = data.Description or title,
			page_css = '<link rel="stylesheet" href="/assets/portfolio/style.css" />',
			header = header,
			content = content,
			footer = footer,
		})
		local output_path = "dist/portfolio/" .. slug .. "/index.html"
		fs_helpers.make_directory("dist/portfolio/" .. slug)
		fs_helpers.write_file(output_path, html)
		print("Built " .. output_path)
	end
end

fs_helpers.copy_directory("src/assets", "dist/assets")
for _, path in ipairs(project_files) do
	local slug = path:match("^portfolio/([^/]+)/project%.md$")
	if slug then
		local assets_directory = "portfolio/" .. slug .. "/assets"
		if fs_helpers.directory_exists(assets_directory) then
			fs_helpers.copy_directory(assets_directory, "dist/assets/portfolio/" .. slug)
		end
	end
end
fs_helpers.copy_directory("src/scripts", "dist/scripts")
