-- module(..., package.seeall)

---------------------------------------------------------------------------------
---------------------------------------------------------------------------------
--
-- xml.lua - XML parser for use with the Corona SDK.
--
-- version: 1.2
--
-- CHANGELOG:
--
-- 1.2 - Created new structure for returned table
-- 1.1 - Fixed base directory issue with the loadFile() function.
--
-- NOTE: This is a modified version of Alexander Makeev's Lua-only XML parser
-- found here: http://lua-users.org/wiki/LuaXml
--
---------------------------------------------------------------------------------
---------------------------------------------------------------------------------
function newParser()

    XmlParser = {};

    function XmlParser:ToXmlString(value)
        value = string.gsub(value, "&", "&amp;"); -- '&' -> "&amp;"
        value = string.gsub(value, "<", "&lt;"); -- '<' -> "&lt;"
        value = string.gsub(value, ">", "&gt;"); -- '>' -> "&gt;"
        value = string.gsub(value, "\"", "&quot;"); -- '"' -> "&quot;"
        value = string.gsub(value, "([^%w%&%;%p%\t% ])",
            function(c)
                return string.format("&#x%X;", string.byte(c))
            end);
        return value;
    end

    function XmlParser:FromXmlString(value)
        -- string.char() raises an error with values that do not fit a byte: leave them untouched
        local function toChar(code)
            return (code >= 0 and code <= 255) and string.char(code) or nil
        end
        value = string.gsub(value, "&#x([%x]+)%;",
            function(h)
                return toChar(tonumber(h, 16))
            end);
        value = string.gsub(value, "&#([0-9]+)%;",
            function(h)
                return toChar(tonumber(h, 10))
            end);
        value = string.gsub(value, "&quot;", "\"");
        value = string.gsub(value, "&apos;", "'");
        value = string.gsub(value, "&gt;", ">");
        value = string.gsub(value, "&lt;", "<");
        value = string.gsub(value, "&amp;", "&");
        return value;
    end

    function XmlParser:ParseArgs(node, s)
        -- NOTE: %f anchors the name at its first character, otherwise a long
        -- word with no '=' is scanned again from each of its characters
        string.gsub(s, "%f[%w](%w+)=([\"'])(.-)%2", function(w, _, a)
            node:addProperty(w, self:FromXmlString(a))
        end)
    end

    function XmlParser:ParseXmlText(xmlText)
        local stack = {}
        local top = newNode()
        stack[#stack + 1] = top
        local ni, c, label, xarg, empty
        local i, j = 1, 1
        -- Text chunks of each node, joined when the node is closed (appending
        -- every chunk to the node value is quadratic)
        local texts = {}
        while true do
            -- NOTE: the tag is delimited with plain searches before being
            -- matched: a single pattern going from '<' to '>' scans the rest
            -- of the text again for each tag that is not closed (quadratic)
            ni = string.find(xmlText, "<%/?[%w_:]", i)
            j = ni and string.find(xmlText, ">", ni, true)
            if not j then break end
            c, label, xarg, empty = string.match(string.sub(xmlText, ni, j), "^<(%/?)([%w_:]+)(.-)(%/?)>$")
            local text = string.sub(xmlText, i, ni - 1);
            if not string.find(text, "^%s*$") then
                texts[top] = texts[top] or {}
                table.insert(texts[top], self:FromXmlString(text))
            end
            if empty == "/" then -- empty element tag
                local lNode = newNode(label)
                self:ParseArgs(lNode, xarg)
                top:addChild(lNode)
            elseif c == "" then -- start tag
                local lNode = newNode(label)
                self:ParseArgs(lNode, xarg)
                stack[#stack + 1] = lNode
		top = lNode
            else -- end tag
                local toclose = table.remove(stack) -- remove top

                if texts[toclose] then
                    toclose:setValue(table.concat(texts[toclose]))
                end
                top = stack[#stack]
                if #stack < 1 then
                    error("XmlParser: nothing to close with " .. label)
                end
                if toclose:name() ~= label then
                    error("XmlParser: trying to close " .. toclose:name() .. " with " .. label)
                end
                top:addChild(toclose)
            end
            i = j + 1
        end
        local text = string.sub(xmlText, i);
        if #stack > 1 then
            error("XmlParser: unclosed " .. stack[#stack]:name())
        end
        if texts[top] then
            top:setValue(table.concat(texts[top]))
        end
        return top
    end

    function XmlParser:loadFile(xmlFilename, base)
        if not base then
            base = system.ResourceDirectory
        end

        local path = system.pathForFile(xmlFilename, base)
        local hFile, err = io.open(path, "r");

        if hFile and not err then
            local xmlText = hFile:read("*a"); -- read file content
            io.close(hFile);
            return self:ParseXmlText(xmlText), nil;
        else
            print(err)
            return nil
        end
    end

    return XmlParser
end

function newNode(name)
    local node = {}
    node.___value = nil
    node.___name = name
    node.___children = {}
    node.___props = {}

    function node:value() return self.___value end
    function node:setValue(val) self.___value = val end
    function node:name() return self.___name end
    function node:setName(name) self.___name = name end
    function node:children() return self.___children end
    function node:numChildren() return #self.___children end
    function node:addChild(child)
        if self[child:name()] ~= nil then
            if type(self[child:name()].name) == "function" then
                local tempTable = {}
                tempTable[#tempTable + 1] = self[child:name()]
                self[child:name()] = tempTable
            end
            table.insert(self[child:name()], child)
        else
            self[child:name()] = child
        end
        self.___children[#self.___children + 1] = child
    end

    function node:properties() return self.___props end
    function node:numProperties() return #self.___props end
    function node:addProperty(name, value)
        local lName = "@" .. name
        if self[lName] ~= nil then
            if type(self[lName]) == "string" then
                local tempTable = {}
                tempTable[#tempTable + 1] = self[lName]
                self[lName] = tempTable
            end
            self[lName][#self[lName] + 1] = value
        else
            self[lName] = value
        end
        self.___props[#self.___props + 1] = { name = name, value = self[name] }
    end

    return node
end
