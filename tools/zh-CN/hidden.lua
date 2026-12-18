-- QA only. The engine can show its window again after Start-Process -WindowStyle Hidden.
-- Hide only this test's own GLFW window once its rendering context exists.
local function hideTestWindow()
 local ffi=require("ffi")
 ffi.cdef[[
  void* glfwGetCurrentContext(void);
  void glfwHideWindow(void*);
 ]]
 local glfw=ffi.load("glfw3")
 glfw.glfwHideWindow(glfw.glfwGetCurrentContext())
end
