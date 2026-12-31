package openfl.display._internal;

#if !flash
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.CapsStyle;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.DisplayObjectShader;
import openfl.display.GradientType;
import openfl.display.InterpolationMethod;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;
import openfl.display.OpenGLRenderer;
import openfl.display.Shader;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.SpreadMethod;
import openfl.display.Stage;
import openfl.display.TriangleCulling;
import openfl.display3D.Context3D;
import openfl.display3D.Context3DClearMask;
import openfl.display3D.textures.RectangleTexture;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.Vector;

/**
	Draws a display object that has a `blendShader`, or a blend mode that takes
	more than to draw the object with other blend factors.

	The shader needs what is behind the object and the object itself as textures,
	and its result replaces what is behind, so that this takes several passes: a
	copy of the area behind, the object, the part of each pixel that the object
	covers, the shader, and its result back to where the object is drawn.

	Blend modes such as `OVERLAY` need what is behind the object as well, but no
	pass for the shader. With any blend mode, an object that draws more than once
	at the same place is drawn into a texture first, as it is blended as a whole.

	There is one of these for each such object, as it keeps the textures.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display3D.textures.TextureBase)
@:access(openfl.display3D.Context3D)
@:access(openfl.display.BitmapData)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.DisplayObjectContainer)
@:access(openfl.display.Graphics)
@:access(openfl.display.OpenGLRenderer)
@:access(openfl.display.Shader)
@:access(openfl.display.SimpleButton)
@:access(openfl.display.Stage)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@SuppressWarnings("checkstyle:FieldDocComment")
class Context3DBlendShader
{
	// Sizes are rounded up to this, as a new size takes new textures and the edges of an object that moves
	// or turns change by a pixel all the time
	private static inline var SIZE_STEP:Int = 32;

	private static var __blendModeShader:BlendModeShader;
	private static var __copyShader:DisplayObjectShader;
	private static var __frontShader:FrontShader;
	private static var __noColorTransform:ColorTransform = new ColorTransform();
	private static var __planeShape:Shape;
	private static var __resultShader:ResultShader;

	private var back:BitmapData;
	private var colorTransform:ColorTransform;
	private var context:Context3D;
	private var coverage:BitmapData;
	private var front:BitmapData;
	private var height:Int;
	private var renderer:OpenGLRenderer;
	private var result:BitmapData;
	private var width:Int;
	private var window:RectangleTexture;
	private var x:Int;
	private var y:Int;

	private function new(context:Context3D, width:Int, height:Int)
	{
		this.context = context;
		this.width = width;
		this.height = height;

		colorTransform = new ColorTransform();
		result = createBitmapData();

		renderer = new OpenGLRenderer(context, result);
		renderer.__isGroup = true;
		renderer.__worldTransform = new Matrix();
	}

	/**
		Draws `object` with its shader or its blend mode, which is not `NORMAL`.
		Returns false if this object is to be drawn as any other.
	**/
	public static function render(object:DisplayObject, parent:OpenGLRenderer):Bool
	{
		if (!object.__renderable || !object.__hasWorldAlpha()) return false;

		var isOpaque = parent.__isOpaque();

		switch (object.__worldBlendMode)
		{
			case SHADER:
				if (object.__blendShader == null) return false;

			case ALPHA, ERASE:
				// They change the alpha of what is behind, and a window has none
				if (isOpaque) return true;
				if (object.__worldBlendMode == ERASE && !parent.__isBlendedAsWhole(object)) return false;

			default:
				if (!needsBack(object.__worldBlendMode, isOpaque) && !parent.__isBlendedAsWhole(object)) return false;
		}

		var area = Rectangle.__pool.get();
		getArea(object, parent, area);
		var isEmpty = area.width <= 0 || area.height <= 0;

		if (!isEmpty)
		{
			var context = parent.__context3D;
			var width = Std.int(Math.min(parent.__displayWidth, Math.ceil(area.width / SIZE_STEP) * SIZE_STEP));
			var height = Std.int(Math.min(parent.__displayHeight, Math.ceil(area.height / SIZE_STEP) * SIZE_STEP));
			var blend = object.__blendRenderer;

			if (blend == null || blend.context != context || blend.width != width || blend.height != height)
			{
				if (blend != null) blend.dispose();
				blend = object.__blendRenderer = new Context3DBlendShader(context, width, height);
			}

			blend.x = Std.int(Math.min(area.x, parent.__displayWidth - width));
			blend.y = Std.int(Math.min(area.y, parent.__displayHeight - height));

			if (object.__worldBlendMode == SHADER)
			{
				blend.draw(object, parent);
			}
			else
			{
				blend.drawBlendMode(object, parent, isOpaque);
			}
		}

		Rectangle.__pool.release(area);
		return !isEmpty;
	}

	// Whether the colors behind an object are needed to blend it. For the others, there are blend factors.
	private static function needsBack(blendMode:BlendMode, isOpaque:Bool):Bool
	{
		return switch (blendMode)
		{
			case ALPHA, DARKEN, DIFFERENCE, HARDLIGHT, INVERT, LIGHTEN, OVERLAY: true;
			// The factors for these are right on an opaque color only
			case MULTIPLY, SUBTRACT: !isOpaque;
			default: false;
		}
	}

	/**
		Frees the textures.
	**/
	public function dispose():Void
	{
		// With the context lost they are gone, and their ids may be those of new ones
		if (context.__stage.context3D != context) return;

		var contextStage = context.__stage.__beginContext();

		for (bitmapData in [back, coverage, front, result])
		{
			if (bitmapData != null) bitmapData.__texture.dispose();
		}

		if (window != null) window.dispose();
		Stage.__endContext(contextStage);
	}

	// The pixels of the render target that the object may change
	private static function getArea(object:DisplayObject, parent:OpenGLRenderer, area:Rectangle):Void
	{
		area.setTo(0, 0, parent.__displayWidth, parent.__displayHeight);

		if (parent.__numClipRects > 0)
		{
			var clipRect = parent.__clipRects[parent.__numClipRects - 1];
			var x = Math.max(area.x, Math.ffloor(clipRect.x));
			var y = Math.max(area.y, Math.ffloor(clipRect.y));
			var right = Math.min(area.right, Math.fceil(clipRect.right));
			var bottom = Math.min(area.bottom, Math.fceil(clipRect.bottom));
			area.setTo(x, y, right - x, bottom - y);
		}

		parent.__getDrawnArea(object, area);
	}

	private function draw(object:DisplayObject, parent:OpenGLRenderer):Void
	{
		if (front == null) front = createBitmapData();

		var state = context.__state;
		var target = state.renderToTexture;
		var targetDepthStencil = state.renderToTextureDepthStencil;
		var targetAntiAlias = state.renderToTextureAntiAlias;
		var targetSurfaceSelector = state.renderToTextureSurfaceSelector;

		copyBack(parent);

		parent.__suspendClipAndMask();
		drawFront(object, parent, false);
		drawCoverage(object);

		// What the shader gets is the object's full color at its edges too: they are smoothed afterward
		if (__frontShader == null) __frontShader = new FrontShader();
		#if !macro // where shaders do not have the fields of their sources
		__frontShader.front.input = result;
		__frontShader.coverage.input = coverage;
		Context3DShaderRunner.run(context, __frontShader, front.__texture, width, height);
		__frontShader.front.input = null;
		__frontShader.coverage.input = null;
		#end

		var shader = object.__blendShader;
		shader.__inputBitmapData[0].input = back;
		shader.__inputBitmapData[1].input = front;
		Context3DShaderRunner.run(context, shader, result.__texture, width, height);
		shader.__inputBitmapData[0].input = null;
		shader.__inputBitmapData[1].input = null;

		// null is the window
		context.setRenderToTexture(target, targetDepthStencil, targetAntiAlias, targetSurfaceSelector);

		parent.__resumeClipAndMask(renderer);
		drawResult(object, parent);
	}

	private function drawBlendMode(object:DisplayObject, parent:OpenGLRenderer, isOpaque:Bool):Void
	{
		var blendMode = object.__worldBlendMode;
		var hasShader = needsBack(blendMode, isOpaque);
		var isWhole = parent.__isColoredAsWhole(object);

		var state = context.__state;
		var target = state.renderToTexture;
		var targetDepthStencil = state.renderToTextureDepthStencil;
		var targetAntiAlias = state.renderToTextureAntiAlias;
		var targetSurfaceSelector = state.renderToTextureSurfaceSelector;

		if (hasShader) copyBack(parent);

		parent.__suspendClipAndMask();
		drawFront(object, parent, isWhole);
		if (blendMode == ALPHA) drawCoverage(object);

		context.setRenderToTexture(target, targetDepthStencil, targetAntiAlias, targetSurfaceSelector);
		parent.__resumeClipAndMask(renderer);
		parent.__pushMaskObject(object);

		var shader:Shader = parent.__defaultDisplayShader;

		if (hasShader)
		{
			if (__blendModeShader == null) __blendModeShader = new BlendModeShader();
			#if !macro
			__blendModeShader.back.input = back;
			__blendModeShader.coverage.input = blendMode == ALPHA ? coverage : null;
			__blendModeShader.isGroup.value = [parent.__isGroup];
			__blendModeShader.mode.value = [BlendModeShader.getMode(blendMode)];
			#end
			shader = parent.__initDisplayShader(__blendModeShader);
			context.setBlendFactors(ONE, ZERO);
		}
		else
		{
			parent.__blendMode = null;
			parent.__setBlendMode(blendMode);
		}

		parent.setShader(shader);
		parent.applyBitmapData(result, false);
		// The alpha of the renderer is in the texture already if that of the object is
		parent.applyAlpha(isWhole ? object.__worldAlpha : 1 / parent.__worldAlpha);
		parent.applyColorTransform(isWhole ? object.__worldColorTransform : null);
		drawResultTexture(parent, shader, isOpaque);

		#if !macro
		if (hasShader)
		{
			__blendModeShader.back.input = null;
			__blendModeShader.coverage.input = null;
		}
		#end

		// The next object sets its own blend mode again
		parent.__blendMode = null;
		parent.__popMaskObject(object);
	}

	// Copies what is behind the object, which is all that was drawn before it
	private function copyBack(parent:OpenGLRenderer):Void
	{
		if (back == null) back = createBitmapData();

		#if lime
		var gl = context.gl;
		context.__flushGLFramebuffer();

		if (!parent.__flipped)
		{
			context.__bindGLTexture2D(back.__texture.__textureID);
			gl.copyTexSubImage2D(gl.TEXTURE_2D, 0, 0, 0, x, y, width, height);
			context.__bindGLTexture2D(null);
			return;
		}

		if (window == null)
		{
			window = context.createRectangleTexture(width, height, BGRA, false);

			if (gl.getParameter(gl.ALPHA_BITS) == 0)
			{
				// OpenGL ES copies from a window without alpha only to a texture without it
				context.__bindGLTexture2D(window.__textureID);
				gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, width, height, 0, gl.RGB, gl.UNSIGNED_BYTE, null);
			}
		}

		var stageWindow = context.__stage.window;
		context.__bindGLTexture2D(window.__textureID);
		gl.copyTexSubImage2D(gl.TEXTURE_2D, 0, 0, 0, x, Std.int(stageWindow.height * stageWindow.scale) - y - height, width, height);
		context.__bindGLTexture2D(null);

		// The rows of a window's pixels go from the bottom up
		if (__copyShader == null)
		{
			__copyShader = new DisplayObjectShader();
			__copyShader.__init();
		}

		__copyShader.__texture.input = BitmapData.fromTexture(window);
		Context3DShaderRunner.run(context, __copyShader, back.__texture, width, height, new Matrix(1, 0, 0, -1, 0, height));
		__copyShader.__texture.input = null;
		#end
	}

	// Draws the object alone, with its alpha, color transform and filters, into `result`. If it `isWhole`, it is drawn
	// without its alpha and its color transform, which then change all of the texture.
	private function drawFront(object:DisplayObject, parent:OpenGLRenderer, isWhole:Bool):Void
	{
		renderer.__allowSmoothing = parent.__allowSmoothing;
		renderer.__pixelRatio = parent.__pixelRatio;
		renderer.__roundPixels = parent.__roundPixels;
		renderer.__stage = parent.__stage;
		renderer.__worldTransform.copyFrom(parent.__worldTransform);
		renderer.__worldTransform.translate(-x, -y);

		var worldColorTransform:ColorTransform = null;

		if (isWhole)
		{
			renderer.__worldAlpha = 1 / object.__worldAlpha;
			renderer.__worldColorTransform = colorTransform;
			worldColorTransform = renderer.__enterOwnColors(object);
		}
		else
		{
			renderer.__worldAlpha = parent.__worldAlpha;
			renderer.__worldColorTransform = parent.__worldColorTransform;
		}

		clear(result);
		renderer.__setRenderTarget(result);
		renderer.__copyShader(parent);

		// The object is blended as a whole, and nothing is behind it here
		var worldBlendMode = object.__worldBlendMode;
		object.__worldBlendMode = NORMAL;
		result.__drawGL(object, renderer);
		object.__worldBlendMode = worldBlendMode;

		renderer.__leaveOwnColors(object, worldColorTransform);
	}

	// Draws how much of each pixel the object covers, whatever its alpha is, into the alpha of `coverage`
	private function drawCoverage(object:DisplayObject):Void
	{
		if (coverage == null) coverage = createBitmapData();
		clear(coverage);
		renderer.__setRenderTarget(coverage);
		renderer.__worldAlpha = 1;
		renderer.__worldColorTransform = null;
		context.setScissorRectangle(null);
		cover(object);
	}

	private function cover(object:DisplayObject):Void
	{
		if (!object.__renderable || !object.__hasWorldAlpha()) return;

		renderer.__pushMaskObject(object);

		if (object.__cacheBitmap != null && object.__renderTransform3D == null)
		{
			coverCacheBitmap(object);
		}
		else
		{
			if (object.__renderTransform3D != null) coverPlane(object);
			if (object.opaqueBackground != null) Context3DDisplayObject.renderBackground(object, renderer);

			switch (object.__drawableType)
			{
				case SPRITE:
					coverGraphics(object);

					var container:DisplayObjectContainer = cast object;
					for (child in container.__children)
					{
						cover(child);
					}

				case SHAPE:
					coverGraphics(object);

				case SIMPLE_BUTTON:
					var button:SimpleButton = cast object;
					if (button.__currentState != null) cover(button.__currentState);

				case BITMAP, TEXT_FIELD, VIDEO:
					renderer.__setBlendMode(NORMAL);
					renderer.__renderDrawableMask(object);

				case TILEMAP:
					// The alpha of the tiles, as they have no mask of their own, without that of the Tilemap
					var worldAlpha = object.__worldAlpha;
					var worldColorTransform = object.__worldColorTransform;
					object.__worldAlpha = 1;
					object.__worldColorTransform = __noColorTransform;
					Context3DTilemap.render(cast object, renderer);
					object.__worldAlpha = worldAlpha;
					object.__worldColorTransform = worldColorTransform;

				default:
			}
		}

		renderer.__popMaskObject(object);
	}

	// A cached object covers all of the pixels its bitmap has in Flash, where that takes one more to the right
	// and at the bottom if the object ends between two pixels
	private function coverCacheBitmap(object:DisplayObject):Void
	{
		var bounds = Rectangle.__pool.get();
		var matrix = Matrix.__pool.get();
		matrix.copyFrom(object.__renderTransform);
		matrix.concat(renderer.__worldTransform);
		object.__getFilterBounds(bounds, matrix);
		var x = Math.ffloor(bounds.x);
		var y = Math.ffloor(bounds.y);
		bounds.setTo(x, y, Math.ffloor(bounds.right) + 1 - x, Math.ffloor(bounds.bottom) + 1 - y);

		// These are pixels already
		var worldTransform = renderer.__worldTransform;
		renderer.__worldTransform = Matrix.__identity;
		renderer.__pushMaskRect(bounds, Matrix.__identity);
		renderer.__worldTransform = worldTransform;
		context.__clear(true, 0, 0, 0, 1, 0, 0, Context3DClearMask.COLOR);
		renderer.__popMaskRect();
		Matrix.__pool.release(matrix);
		Rectangle.__pool.release(bounds);
	}

	// An object in 3D covers all of its bounds in its plane, as it is drawn from a bitmap in Flash
	private function coverPlane(object:DisplayObject):Void
	{
		if (__planeShape == null) __planeShape = new Shape();
		var bounds = Rectangle.__pool.get();
		object.__getFilterBounds(bounds, Matrix.__identity);
		__planeShape.graphics.clear();
		__planeShape.graphics.beginFill(0);
		__planeShape.graphics.drawRect(bounds.x, bounds.y, bounds.width, bounds.height);
		Rectangle.__pool.release(bounds);
		renderCoverage(__planeShape, object);
	}

	// Draws the same shape with opaque fills and lines
	private function coverGraphics(object:DisplayObject):Void
	{
		var graphics = object.__graphics;
		if (graphics == null) return;

		var shape = graphics.__coverage;

		if (shape == null)
		{
			shape = new Shape();
			shape.graphics.copyFrom(graphics);
			// Drawn by the same renderer, so that both have the same edges
			var commands = new CoverageCommands(graphics.__commands, graphics.__bitmap != null && !graphics.__isDrawnInHardware);
			shape.graphics.__commands = commands;
			shape.graphics.__visible = commands.isVisible;
			graphics.__coverage = shape;
		}

		shape.__isMask = object.__isMask;
		shape.__rotation = object.__rotation;
		shape.__scale9Grid = object.__scale9Grid;
		shape.__scaleX = object.__scaleX;
		shape.__scaleY = object.__scaleY;
		shape.__skew = object.__skew;
		shape.__skew = object.__skew;
		shape.__worldScale9Grid = object.__worldScale9Grid;
		renderCoverage(shape, object);
	}

	// Draws `shape` where `object` is
	private function renderCoverage(shape:Shape, object:DisplayObject):Void
	{
		shape.__renderable = true;
		shape.__renderProjection = object.__renderProjection;
		shape.__renderProjectionBase = object.__renderProjectionBase;
		shape.__renderTransform.copyFrom(object.__renderTransform);
		shape.__renderTransform3D = object.__renderTransform3D;
		shape.__worldAlpha = 1;
		Context3DShape.render(shape, renderer);
	}

	// Puts the shader's result in the place of what is behind, as far as the object covers it
	private function drawResult(object:DisplayObject, parent:OpenGLRenderer):Void
	{
		if (__resultShader == null) __resultShader = new ResultShader();
		var shader = __resultShader;

		parent.__pushMaskObject(object);
		context.setBlendFactors(ONE, ZERO);

		parent.setShader(shader);
		#if !macro
		shader.back.input = back;
		shader.coverage.input = coverage;
		shader.front.input = front;
		shader.result.input = result;
		shader.isGroup.value = [parent.__isGroup];
		#end

		drawResultTexture(parent, shader, parent.__isOpaque());

		#if !macro
		shader.back.input = null;
		shader.coverage.input = null;
		shader.front.input = null;
		shader.result.input = null;
		#end

		// The next object sets its own blend mode again
		parent.__blendMode = null;
		parent.__popMaskObject(object);
	}

	// Draws the pixels of `result` where they belong
	private function drawResultTexture(parent:OpenGLRenderer, shader:Shader, isOpaque:Bool):Void
	{
		var worldTransform = parent.__worldTransform;
		parent.__worldTransform = new Matrix(1, 0, 0, 1, x, y);
		parent.applyMatrix(parent.__getMatrix(Matrix.__identity, NEVER));
		parent.__worldTransform = worldTransform;
		parent.updateShader();

		// The stage stays opaque: a canvas would let the page show through
		if (isOpaque) context.setColorMask(true, true, true, false);

		context.setVertexBufferAt(shader.__position.index, result.getVertexBuffer(context), 0, FLOAT_3);
		context.setVertexBufferAt(shader.__textureCoord.index, result.getVertexBuffer(context), 3, FLOAT_2);
		context.drawTriangles(result.getIndexBuffer(context));
		context.setColorMask(true, true, true, true);
		parent.__clearShader();
	}

	private function clear(bitmapData:BitmapData):Void
	{
		context.setRenderToTexture(bitmapData.__texture, true);
		context.clear(0, 0, 0, 0, 0, 0, Context3DClearMask.COLOR);
	}

	private function createBitmapData():BitmapData
	{
		// Not made for rendering at once: that would bind its framebuffer without the context knowing, and the
		// copy of what is behind would be of this one
		return BitmapData.fromTexture(context.createRectangleTexture(width, height, BGRA, false));
	}
}

// The commands of a Graphics object with each fill and line made opaque
private class CoverageCommands extends DrawCommandBuffer
{
	// As in Flash, a shape covers what each of its fills and lines does, unless none of them can be seen
	public var isVisible:Bool = false;

	public function new(commands:DrawCommandBuffer, isSoftware:Bool)
	{
		super();

		// With a command to begin with, append() writes each command again, and this one says which renderer
		// draws the shape: the OpenGL one does not take a winding
		if (isSoftware)
		{
			windingEvenOdd();
		}
		else
		{
			endFill();
		}

		append(commands);
	}

	public override function beginBitmapFill(bitmap:BitmapData, matrix:Matrix, repeat:Bool, smooth:Bool):Void
	{
		isVisible = true;
		super.beginFill(0, 1);
	}

	public override function beginFill(color:Int, alpha:Float):Void
	{
		if (Std.int(alpha * 0xFF) > 0) isVisible = true;
		super.beginFill(0, 1);
	}

	public override function beginGradientFill(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, matrix:Matrix,
			spreadMethod:SpreadMethod, interpolationMethod:InterpolationMethod, focalPointRatio:Float):Void
	{
		isVisible = true;
		super.beginFill(0, 1);
	}

	public override function beginShaderFill(shaderBuffer:ShaderBuffer, matrix:Matrix = null):Void
	{
		isVisible = true;
		super.beginFill(0, 1);
	}

	public override function drawTriangles(vertices:Vector<Float>, indices:Vector<Int>, uvtData:Vector<Float>, culling:TriangleCulling):Void
	{
		super.drawTriangles(vertices, indices, null, culling);
	}

	public override function lineBitmapStyle(bitmap:BitmapData, matrix:Matrix, repeat:Bool, smooth:Bool):Void
	{
		isVisible = true;
	}

	public override function lineGradientStyle(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, matrix:Matrix,
			spreadMethod:SpreadMethod, interpolationMethod:InterpolationMethod, focalPointRatio:Float):Void
	{
		isVisible = true;
	}

	public override function lineShaderStyle(shader:Shader, matrix:Matrix):Void
	{
		isVisible = true;
	}

	public override function lineStyle(thickness:Null<Float>, color:Int, alpha:Float, pixelHinting:Bool, scaleMode:LineScaleMode, caps:CapsStyle,
			joints:JointStyle, miterLimit:Float):Void
	{
		if (thickness != null && Std.int(alpha * 0xFF) > 0) isVisible = true;
		super.lineStyle(thickness, 0, 1, pixelHinting, scaleMode, caps, joints, miterLimit);
	}

	public override function overrideBlendMode(blendMode:BlendMode):Void {}
}

// The colors that Flash's blend modes give, in the place of what is behind the object
private class BlendModeShader extends DisplayObjectShader
{
	@:glFragmentSource("#pragma header

		uniform sampler2D back;
		uniform sampler2D coverage;
		uniform bool isGroup;
		uniform float mode;

		float hardLight(float front, float back) {

			return front <= 0.5 ? 2.0 * front * back : 1.0 - 2.0 * (1.0 - front) * (1.0 - back);

		}

		void main(void) {

			#pragma body

			vec4 front = gl_FragColor;
			vec4 behind = texture2D(back, openfl_TextureCoordv);

			if (mode < 0.5) {

				// alpha: also where the object is transparent
				gl_FragColor = behind * (1.0 - texture2D(coverage, openfl_TextureCoordv).a + front.a);
				return;

			}

			if (front.a == 0.0) discard;

			// As in Flash, an object is drawn as it is where the group it is in is still empty
			if (isGroup && behind.a == 0.0) return;

			if (mode < 1.5) {

				// subtract
				gl_FragColor = vec4(max(behind.rgb - front.rgb, 0.0), min(front.a + behind.a, 1.0));
				return;

			}

			vec3 colorInFront = front.rgb / front.a;
			vec3 colorBehind = behind.a > 0.0 ? behind.rgb / behind.a : vec3(0.0);
			vec3 blended;

			if (mode < 2.5) { // multiply

				blended = colorInFront * colorBehind;

			} else if (mode < 3.5) { // darken

				blended = min(colorInFront, colorBehind);

			} else if (mode < 4.5) { // lighten

				blended = max(colorInFront, colorBehind);

			} else if (mode < 5.5) { // difference

				blended = abs(colorInFront - colorBehind);

			} else if (mode < 6.5) { // invert

				blended = 1.0 - colorBehind;
				front.rgb = vec3(front.a);

			} else if (mode < 7.5) { // overlay

				blended = vec3(hardLight(colorBehind.r, colorInFront.r), hardLight(colorBehind.g, colorInFront.g), hardLight(colorBehind.b, colorInFront.b));

			} else { // hardlight

				blended = vec3(hardLight(colorInFront.r, colorBehind.r), hardLight(colorInFront.g, colorBehind.g), hardLight(colorInFront.b, colorBehind.b));

			}

			gl_FragColor = vec4(front.rgb * (1.0 - behind.a) + blended * front.a * behind.a + behind.rgb * (1.0 - front.a),
				front.a + behind.a * (1.0 - front.a));

		}")
	public function new()
	{
		super();
	}

	public static function getMode(blendMode:BlendMode):Float
	{
		return switch (blendMode)
		{
			case ALPHA: 0;
			case SUBTRACT: 1;
			case MULTIPLY: 2;
			case DARKEN: 3;
			case LIGHTEN: 4;
			case DIFFERENCE: 5;
			case INVERT: 6;
			case OVERLAY: 7;
			default: 8;
		}
	}
}

// The object's color where its edge covers a part of the pixel only
private class FrontShader extends Shader
{
	@:glFragmentSource("varying vec2 openfl_TextureCoordv;

		uniform sampler2D front;
		uniform sampler2D coverage;

		void main(void) {

			float covered = texture2D(coverage, openfl_TextureCoordv).a;
			vec4 color = texture2D(front, openfl_TextureCoordv);

			gl_FragColor = covered > 0.0 ? min(color / covered, 1.0) : color;

		}")
	@:glVertexSource("attribute vec4 openfl_Position;
		attribute vec2 openfl_TextureCoord;
		varying vec2 openfl_TextureCoordv;

		uniform mat4 openfl_Matrix;

		void main(void) {

			openfl_TextureCoordv = openfl_TextureCoord;
			gl_Position = openfl_Matrix * openfl_Position;

		}")
	public function new()
	{
		super();
	}
}

// The shader's result where the object is, and what was there where it is not. Flash draws the object
// itself where the group it is in is still empty.
private class ResultShader extends Shader
{
	@:glFragmentSource("varying vec2 openfl_TextureCoordv;

		uniform sampler2D back;
		uniform sampler2D coverage;
		uniform sampler2D front;
		uniform sampler2D result;
		uniform bool isGroup;

		void main(void) {

			float covered = texture2D(coverage, openfl_TextureCoordv).a;
			vec4 color = texture2D(back, openfl_TextureCoordv);

			if (covered == 0.0) discard;

			if (isGroup && color.a == 0.0) {

				gl_FragColor = texture2D(front, openfl_TextureCoordv) * covered;

			} else {

				gl_FragColor = mix(color, texture2D(result, openfl_TextureCoordv), covered);

			}

		}")
	@:glVertexSource("attribute vec4 openfl_Position;
		attribute vec2 openfl_TextureCoord;
		varying vec2 openfl_TextureCoordv;

		uniform mat4 openfl_Matrix;

		void main(void) {

			openfl_TextureCoordv = openfl_TextureCoord;
			gl_Position = openfl_Matrix * openfl_Position;

		}")
	public function new()
	{
		super();
	}
}
#end
