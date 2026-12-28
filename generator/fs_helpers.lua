local fs_helpers = {}

function fs_helpers.read_file(path)
	local file, err = io.open(path, "rb")
	if not file then
		error("Could not read " .. path .. ": " .. err)
	end
	local contents = file:read("*a")
	file:close()

	return contents
end

function fs_helpers.write_file(path, contents)
	local file, err = io.open(path, "wb")
	if not file then
		error("Could not write " .. path .. ": " .. err)
	end
	file:write(contents)
	file:close()
end

function fs_helpers.make_directory(path)
	local ok = os.execute('mkdir -p "' .. path .. '"')
	if ok ~= true and ok ~= 0 then
		error("Could not create directory " .. path)
	end
end

function fs_helpers.directory_exists(path)
	local safe_path = path:gsub("'", "'\\''")
	local ok = os.execute("test -d '" .. safe_path .. "'")
	return ok == true or ok == 0
end

function fs_helpers.scan_dir(path)
	local directories = {}
	local files = {}

	-- Escape single quotes in the path to prevent shell injection
	local safe_path = path:gsub("'", "'\\''")
	local dir_handle = io.popen("find '" .. safe_path .. "' -mindepth 1 -type d")
	local file_handle = io.popen("find '" .. safe_path .. "' -mindepth 1 -type f")

	if not dir_handle or not file_handle then
		error("Failed to run find command")
	end

	for entry in dir_handle:lines() do
		table.insert(directories, entry)
	end

	for entry in file_handle:lines() do
		table.insert(files, entry)
	end

	dir_handle:close()
	file_handle:close()
	return directories, files
end

function fs_helpers.copy_directory(source, destination)
	fs_helpers.make_directory(destination)

	local directories, files = fs_helpers.scan_dir(source)
	for _, directory in ipairs(directories) do
		local relative_path = directory:sub(#source + 2)
		fs_helpers.make_directory(destination .. "/" .. relative_path)
	end

	for _, file in ipairs(files) do
		local relative_path = file:sub(#source + 2)
		fs_helpers.write_file(destination .. "/" .. relative_path, fs_helpers.read_file(file))
	end
end

return fs_helpers
