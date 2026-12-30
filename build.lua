-- A tiny, dependency-free static site generator

local fs_helpers = require("generator.fs_helpers")
local markdown = require("generator.markdown")
local html_helpers = require("generator.html")
local open_graph = require("generator.open_graph")
local project_renderer = require("generator.project_renderer")
local render = html_helpers.render
local html_tag = html_helpers.tag

local site_url = "https://theinfinityglitch.dev"
open_graph.reset()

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
		content = render(content, { projects = project_renderer.render_cards() })
	end
	local page_path = page.path == "index.html" and "/" or "/" .. page.path:gsub("index%.html$", "")
	local social_title = page.title == "Home" and "The Infinity Glitch" or page.title .. " - The Infinity Glitch"
	local image_title = page.title == "Home" and "Antonio Alan" or page.title
	local image_description = page.title == "Home" and "Just a 18yo creating games and software for fun." or page.description
	local image_path = page.path == "index.html" and "src/assets/me.jpg" or nil
	local social_image = open_graph.generate(
		"page-" .. page.path:gsub("[^%w%-]", "-"),
		image_title,
		image_description,
		image_path,
		image_path and "portrait" or nil
	)
	local page_html = render(layout, {
		title = page.title,
		description = page.description,
		open_graph = open_graph.meta_tags(site_url .. page_path, social_title, page.description, site_url .. social_image),
		page_css = page.css and html_tag("link", { rel = "stylesheet", href = page.css }) or "",
		header = header,
		content = content,
		footer = footer,
	})
	local output_path = "dist/" .. page.path
	local directory = output_path:match("^(.*)/[^/]+$")
	if directory then
		fs_helpers.make_directory(directory)
	end
	fs_helpers.write_file(output_path, page_html)
	print("Built " .. output_path)
end

local _, project_files = fs_helpers.scan_dir("portfolio")
table.sort(project_files)
for _, path in ipairs(project_files) do
	local slug = path:match("^portfolio/([^/]+)/project%.md$")
	if slug then
		local source = fs_helpers.read_file(path)
		local data = markdown.parse_document(source)
		local content, title = project_renderer.render_page(slug, data)
		local page_path = "/portfolio/" .. slug .. "/"
		local social_title = title .. " - The Infinity Glitch"
		local social_description = data.Description or title
		local cover_path
		if data.Cover and data.Cover ~= "" and not data.Cover:match("^/") and not data.Cover:match("^https?://") then
			local candidate = "portfolio/" .. slug .. "/" .. data.Cover
			local cover_file = io.open(candidate, "rb")
			if cover_file then
				cover_file:close()
				cover_path = candidate
			end
		end
		local social_image = open_graph.generate("project-" .. slug, title, social_description, cover_path, "cover")
		local project_page_html = render(layout, {
			title = title,
			description = social_description,
			open_graph = open_graph.meta_tags(site_url .. page_path, social_title, social_description, site_url .. social_image),
			page_css = html_tag("link", { rel = "stylesheet", href = "/assets/portfolio/style.css" }),
			header = header,
			content = content,
			footer = footer,
		})
		local output_path = "dist/portfolio/" .. slug .. "/index.html"
		fs_helpers.make_directory("dist/portfolio/" .. slug)
		fs_helpers.write_file(output_path, project_page_html)
		print("Built " .. output_path)
	end
end

open_graph.cleanup()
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
