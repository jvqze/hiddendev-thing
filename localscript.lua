-- Particle OOP (metatable)
local Particle = {}
Particle.__index = Particle

-- Simulation parameters
local particleCount = 50
local spaceWidth = 200
local spaceHeight = 200

-- Particle constructor
-- Creates a new particle instance with specified properties
function Particle.new(x, y, vx, vy, mass, radius, color, behavior)
	local self = setmetatable({}, Particle)
	self.x = x  -- x position of the particle
	self.y = y  -- y position of the particle
	self.vx = vx  -- x velocity of the particle
	self.vy = vy  -- y velocity of the particle
	self.mass = mass  -- mass of the particle
	self.radius = radius  -- radius of the particle
	self.color = color  -- color of the particle for visualization
	self.behavior = behavior  -- unique behavior of the particle (gravity, repel, attract, none)
	self.originalY = y  -- original y position for gravity animation
	return self
end

-- Update the particle's position based on its velocity
function Particle:update(dt)
	self.x = self.x + self.vx * dt  -- update x position
	self.y = self.y + self.vy * dt  -- update y position
end

-- Apply a force to the particle, changing its velocity
-- fx: force in the x direction
-- fy: force in the y direction
function Particle:applyForce(fx, fy)
	local ax = fx / self.mass  -- calculate x acceleration
	local ay = fy / self.mass  -- calculate y acceleration
	self.vx = self.vx + ax  -- update x velocity
	self.vy = self.vy + ay  -- update y velocity
end

-- Detect collision with another particle and resolve it
-- other: the other particle to check collision with
function Particle:collide(other)
	local dx = other.x - self.x  -- x distance between particles
	local dy = other.y - self.y  -- y distance between particles
	local distance = math.sqrt(dx * dx + dy * dy)  -- distance between particles

	if distance < self.radius + other.radius then  -- check if particles are colliding
		local nx = dx / distance  -- normalize x distance
		local ny = dy / distance  -- normalize y distance
		local p = 2 * (self.vx * nx + self.vy * ny - other.vx * nx - other.vy * ny) / (self.mass + other.mass)  -- collision response
		self.vx = self.vx - p * other.mass * nx  -- update x velocity for self
		self.vy = self.vy - p * other.mass * ny  -- update y velocity for self
		other.vx = other.vx + p * self.mass * nx  -- update x velocity for other
		other.vy = other.vy + p * self.mass * ny  -- update y velocity for other
	end
end

-- Ensure particles stay within the boundaries of the space
-- width: width of the space
-- height: height of the space
function Particle:checkBounds(width, height)
	if self.x - self.radius < 0 then
		self.x = self.radius  -- keep particle within left boundary
		self.vx = -self.vx  -- reverse x velocity
	elseif self.x + self.radius > width then
		self.x = width - self.radius  -- keep particle within right boundary
		self.vx = -self.vx  -- reverse x velocity
	end

	if self.y - self.radius < 0 then
		self.y = self.radius  -- keep particle within top boundary
		self.vy = -self.vy  -- reverse y velocity
	elseif self.y + self.radius > height then
		self.y = height - self.radius  -- keep particle within bottom boundary
		self.vy = -self.vy  -- reverse y velocity
	end
end

-- Draw the particle
-- This function is called to visualize the particle in the simulation
function Particle:draw()
	local part = Instance.new("Part")
	part.Name = "Particle"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(self.radius * 2, self.radius * 2, self.radius * 2)
	part.Position = Vector3.new(self.x, self.y, 0)
	part.Anchored = true
	part.Color = self.color
	part.Parent = game.Workspace
end

-- Particle System to manage multiple particles
local ParticleSystem = {}
ParticleSystem.__index = ParticleSystem

-- ParticleSystem constructor
-- Creates a new ParticleSystem instance
function ParticleSystem.new()
	local self = setmetatable({}, ParticleSystem)
	self.particles = {}  -- table to hold all particles
	self.attractor = nil  -- special attractor particle
	return self
end

-- Add a new particle to the system
-- particle: the particle instance to add
function ParticleSystem:addParticle(particle)
	table.insert(self.particles, particle)
end

-- Remove a particle from the system
-- particle: the particle instance to remove
function ParticleSystem:removeParticle(particle)
	for i, p in ipairs(self.particles) do
		if p == particle then
			table.remove(self.particles, i)
			break
		end
	end
end

-- Set a special attractor particle
-- particle: the particle to set as attractor
function ParticleSystem:setAttractor(particle)
	self.attractor = particle
end

-- Update all particles in the system
-- dt: delta time since the last update
function ParticleSystem:update(dt)
	-- Update positions of all particles
	for _, particle in ipairs(self.particles) do
		particle:update(dt)
	end
	-- Handle collisions between particles
	for i = 1, #self.particles - 1 do
		for j = i + 1, #self.particles do
			self.particles[i]:collide(self.particles[j])
		end
	end
	-- Check boundaries for each particle
	for _, particle in ipairs(self.particles) do
		particle:checkBounds(spaceWidth, spaceHeight)
	end
	-- Handle attractor if it exists
	if self.attractor then
		for _, particle in ipairs(self.particles) do
			if particle ~= self.attractor then
				local dx = self.attractor.x - particle.x
				local dy = self.attractor.y - particle.y
				local distance = math.sqrt(dx * dx + dy * dy)
				local force = 100 / (distance * distance)
				particle:applyForce(dx * force, dy * force)
			end
		end
	end
end

-- Draw all particles in the system
function ParticleSystem:draw()
	-- Clear previous particles from the workspace
	for _, part in ipairs(game.Workspace:GetChildren()) do
		if part.Name == "Particle" then
			part:Destroy()
		end
	end

	-- Create new visual representation of the particles
	for _, particle in ipairs(self.particles) do
		particle:draw()
	end
end

-- Handle unique behaviors for particles
-- dt: delta time since the last update
function ParticleSystem:handleBehaviors(dt)
	for _, particle in ipairs(self.particles) do
		if particle.behavior == "gravity" then
			-- Apply gravity force to the particle
			particle:applyForce(0, particle.mass * 9.8)
			-- Lerp the y position for a smooth gravity effect
			particle.y = particle.y + (particle.originalY - particle.y) * 0.1 * dt
		elseif particle.behavior == "repel" then
			-- Apply a repelling force from other particles
			for _, other in ipairs(self.particles) do
				if particle ~= other then
					local dx = particle.x - other.x
					local dy = particle.y - other.y
					local distance = math.sqrt(dx * dx + dy * dy)
					if distance < 50 then
						local force = 100 / (distance * distance)
						particle:applyForce(dx * force, dy * force)
					end
				end
			end
		elseif particle.behavior == "attract" then
			-- Apply an attracting force towards the center of the space
			local centerX, centerY = spaceWidth / 2, spaceHeight / 2
			local dx = centerX - particle.x
			local dy = centerY - particle.y
			local distance = math.sqrt(dx * dx + dy * dy)
			local force = 50 / (distance * distance)
			particle:applyForce(dx * force, dy * force)
		end
	end
end

-- Particle system with behaviors
local simulation = ParticleSystem.new()

-- Initialize particles with various behaviors
for i = 1, particleCount do
	local x = math.random() * spaceWidth
	local y = math.random() * spaceHeight
	local vx = (math.random() - 0.5) * 10
	local vy = (math.random() - 0.5) * 10
	local mass = math.random() * 10 + 1
	local radius = math.random() * 2 + 1
	local color = Color3.new(math.random(),math.random(),math.random())
	local behavior = "none"

	-- Assign random behaviors to particles
	local behaviorChance = math.random()
	if behaviorChance < 0.3 then
		behavior = "gravity"
	elseif behaviorChance < 0.6 then
		behavior = "repel"
	elseif behaviorChance < 0.9 then
		behavior = "attract"
	end

	local particle = Particle.new(x, y, vx, vy, mass, radius, color, behavior)
	simulation:addParticle(particle)
end

-- Render loop to update and draw the simulatio

-- Function to toggle particle visibility
function ParticleSystem:toggleVisibility()
	for _, particle in ipairs(self.particles) do
		local part = particle.part
		if part then
			part.Transparency = part.Transparency == 1 and 0 or 1
		end
	end
end

-- Function to increase particle count
function ParticleSystem:increaseParticleCount()
	for i = 1, 10 do
		local x = math.random() * spaceWidth
		local y = math.random() * spaceHeight
		local vx = (math.random() - 0.5) * 10
		local vy = (math.random() - 0.5) * 10
		local mass = math.random() * 10 + 1
		local radius = math.random() * 2 + 1
		local color = Color3.new(math.random(), math.random(), math.random())
		local behavior = "none"
		local behaviorChance = math.random()
		if behaviorChance < 0.3 then
			behavior = "gravity"
		elseif behaviorChance < 0.6 then
			behavior = "repel"
		elseif behaviorChance < 0.9 then
			behavior = "attract"
		end
		local particle = Particle.new(x, y, vx, vy, mass, radius, color, behavior)
		self:addParticle(particle)
	end
end

-- Function to decrease particle count
function ParticleSystem:decreaseParticleCount()
	for i = 1, 10 do
		if #self.particles > 0 then
			table.remove(self.particles, #self.particles)
		end
	end
end

-- Example function to demonstrate additional features
function ParticleSystem:demoAdditionalFeatures()
	self:applyWindForce()
	self:applyRandomJitter()
	self:enhancedCollisionDetection()
end

-- Apply wind force to all particles
function ParticleSystem:applyWindForce()
	for _, particle in ipairs(self.particles) do
		local windForce = 10  -- Example wind force value
		particle:applyForce(windForce, 0)
	end
end

-- Apply random jitter to all particles
function ParticleSystem:applyRandomJitter()
	for _, particle in ipairs(self.particles) do
		local jitterForceX = (math.random() - 0.5) * 2
		local jitterForceY = (math.random() - 0.5) * 2
		particle:applyForce(jitterForceX, jitterForceY)
	end
end

-- Enhanced collision detection with boundary particles
function ParticleSystem:enhancedCollisionDetection()
	for i = 1, #self.particles - 1 do
		for j = i + 1, #self.particles do
			local particle1 = self.particles[i]
			local particle2 = self.particles[j]
			local dx = particle2.x - particle1.x
			local dy = particle2.y - particle1.y
			local distance = math.sqrt(dx * dx + dy * dy)
			if distance < particle1.radius + particle2.radius then
				-- Resolve collision with boundary constraints
				local nx = dx / distance
				local ny = dy / distance
				local p = 2 * (particle1.vx * nx + particle1.vy * ny - particle2.vx * nx - particle2.vy * ny) / (particle1.mass + particle2.mass)
				particle1.vx = particle1.vx - p * particle2.mass * nx
				particle1.vy = particle1.vy - p * particle2.mass * ny
				particle2.vx = particle2.vx + p * particle1.mass * nx
				particle2.vy = particle2.vy + p * particle1.mass * ny
				-- Move particles slightly apart to avoid overlap
				local overlap = (particle1.radius + particle2.radius - distance) / 2
				particle1.x = particle1.x - nx * overlap
				particle1.y = particle1.y - ny * overlap
				particle2.x = particle2.x + nx * overlap
				particle2.y = particle2.y + ny * overlap
			end
		end
	end
end

-- Initialization
local simulation = ParticleSystem.new()

-- Create initial particles
for i = 1, particleCount do
	local x = math.random() * spaceWidth
	local y = math.random() * spaceHeight
	local vx = (math.random() - 0.5) * 10
	local vy = (math.random() - 0.5) * 10
	local mass = math.random() * 10 + 1
	local radius = math.random() * 2 + 1
	local color = Color3.new(math.random(), math.random(), math.random())
	local behavior = "none"

	local behaviorChance = math.random()
	if behaviorChance < 0.3 then
		behavior = "gravity"
	elseif behaviorChance < 0.6 then
		behavior = "repel"
	elseif behaviorChance < 0.9 then
		behavior = "attract"
	end

	local particle = Particle.new(x, y, vx, vy, mass, radius, color, behavior)
	simulation:addParticle(particle)
end

-- Bind user input for interactions
game:GetService("UserInputService").InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local mouse = game.Players.LocalPlayer:GetMouse()
		local x = mouse.Hit.Position.X
		local y = mouse.Hit.Position.Y
		local vx = (math.random() - 0.5) * 10
		local vy = (math.random() - 0.5) * 10
		local mass = math.random() * 10 + 1
		local radius = math.random() * 2 + 1
		local color = Color3.new(math.random(), math.random(), math.random())
		local behavior = "none"

		local behaviorChance = math.random()
		if behaviorChance < 0.3 then
			behavior = "gravity"
		elseif behaviorChance < 0.6 then
			behavior = "repel"
		elseif behaviorChance < 0.9 then
			behavior = "attract"
		end

		local particle = Particle.new(x, y, vx, vy, mass, radius, color, behavior)
		simulation:addParticle(particle)
	elseif input.KeyCode == Enum.KeyCode.A then
		local mouse = game.Players.LocalPlayer:GetMouse()
		local x = mouse.Hit.Position.X
		local y = mouse.Hit.Position.Y
		local vx = 0
		local vy = 0
		local mass = 50  -- Heavy mass for attractor
		local radius = 5
		local color = Color3.new(1, 0, 0)  -- Red color for attractor
		local behavior = "none"

		local attractor = Particle.new(x, y, vx, vy, mass, radius, color, behavior)
		simulation:setAttractor(attractor)
		simulation:addParticle(attractor)
	elseif input.KeyCode == Enum.KeyCode.V then
		simulation:toggleVisibility()
	elseif input.KeyCode == Enum.KeyCode.Plus or input.KeyCode == Enum.KeyCode.KeypadPlus then
		simulation:increaseParticleCount()
	elseif input.KeyCode == Enum.KeyCode.Minus or input.KeyCode == Enum.KeyCode.KeypadMinus then
		simulation:decreaseParticleCount()
	elseif input.KeyCode == Enum.KeyCode.D then
		simulation:demoAdditionalFeatures()
	end
end)

-- Render loop to update and draw the simulation
game:GetService("RunService").RenderStepped:Connect(function(dt)
	local sdt = math.min(dt, 0.1)  -- Preventing large dt values for stability
	simulation:update(sdt)
	simulation:handleBehaviors(sdt)
	simulation:draw()
end)


