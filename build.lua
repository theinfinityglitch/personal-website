-- A tiny, dependency-free static site generator

local function read_file(path)
	local file, err = io.open(path, "r")
	if not file then
		error("Could not read " .. path .. ": " .. err)
	end
	local contents = file:read("*a")
	file:close()

	return contents
end

local function write_file(path, contents)
	local file, err = io.open(path, "w")
	if not file then
		error("Could not write " .. path .. ": " .. err)
	end
	file:write(contents)
	file:close()
end

local function make_directory(path)
	local ok = os.execute('mkdir -p "' .. path .. '"')
	if ok ~= true and ok ~= 0 then
		error("Could not create directory " .. path)
	end
end

local layout = read_file("src/templates/layout.html")
local header = read_file("src/components/header.html")
local footer = read_file("src/components/footer.html")

make_directory("dist/assets")
