---@meta

---Camera API documentation
---@class camera
camera = {}

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_cameras#camera.get_cameras
---
---This function returns a table with all the camera URLs that have been
---registered in the render context.
---@return table cameras a table with all camera URLs
function camera.get_cameras() end

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_enabled#camera.get_enabled
---
---get enabled
---@param camera url|handle|nil camera id
---@return bool flag true if the camera is enabled
function camera.get_enabled(camera) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_projection#camera.get_projection
---
---get projection matrix
---@param camera url|handle|nil camera id
---@return matrix4 projection the projection matrix.
function camera.get_projection(camera) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_view#camera.get_view
---
---get view matrix
---@param camera url|handle|nil camera id
---@return matrix4 view the view matrix.
function camera.get_view(camera) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_aspect_ratio#camera.get_aspect_ratio
---
---get aspect ratio
---@param camera url|handle|nil camera id
---@return number aspect_ratio the aspect ratio.
function camera.get_aspect_ratio(camera) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_far_z#camera.get_far_z
---
---get far z
---@param camera url|handle|nil camera id
---@return number far_z the far z.
function camera.get_far_z(camera) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_fov#camera.get_fov
---
---get field of view
---@param camera url|handle|nil camera id
---@return number fov the field of view.
function camera.get_fov(camera) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_near_z#camera.get_near_z
---
---get near z
---@param camera url|handle|nil camera id
---@return number near_z the near z.
function camera.get_near_z(camera) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.get_orthographic_zoom#camera.get_orthographic_zoom
---
---get orthographic zoom
---@param camera url|handle|nil camera id
---@return boolean orthographic_zoom true if the camera is using an orthographic projection.
function camera.get_orthographic_zoom(camera) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.set_aspect_ratio#camera.set_aspect_ratio
---
---set aspect ratio
---@param camera url|handle|nil camera id
---@param aspect_ratio number the aspect ratio.
function camera.set_aspect_ratio(camera, aspect_ratio) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.set_far_z#camera.set_far_z
---
---set far z
---@param camera url|handle|nil camera id
---@param far_z number the far z.
function camera.set_far_z(camera, far_z) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.set_fov#camera.set_fov
---
---set field of view
---@param camera url|handle|nil camera id
---@param fov number the field of view.
function camera.set_fov(camera, fov) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.set_near_z#camera.set_near_z
---
---set near z
---@param camera url|handle|nil camera id
---@param near_z number the near z.
function camera.set_near_z(camera, near_z) end

---Docs: https://defold.com/ref/stable/camera/?q=camera.set_orthographic_zoom#camera.set_orthographic_zoom
---
---set orthographic zoom
---@param camera url|handle|nil camera id
---@param orthographic_zoom boolean true if the camera is using an orthographic projection.
function camera.set_orthographic_zoom(camera, orthographic_zoom) end

---
---Post this message to a camera-component to set its properties at run-time.
---
---@class set_camera_msg
---@field aspect_ratio number aspect ratio of the screen (width divided by height)
---@field fov number field of view of the lens, measured as the angle in radians between the right and left edge
---@field near_z number position of the near clipping plane (distance from camera along relative z)
---@field far_z number position of the far clipping plane (distance from camera along relative z)
---@field orthographic_projection bool set to use an orthographic projection
---@field orthographic_zoom number zoom level when the camera is using an orthographic projection

