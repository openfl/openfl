package openfl.display._internal;

#if !flash
import openfl.display.DisplayObject;
import openfl.display.OpenGLRenderer;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if gl_stats
import openfl.display._internal.stats.Context3DStats;
import openfl.display._internal.stats.DrawCallContext;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display3D.Context3D)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.Shader)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@SuppressWarnings("checkstyle:FieldDocComment")
class Context3DDisplayObject
{
	public static inline function render(displayObject:DisplayObject, renderer:OpenGLRenderer):Void
	{
		if (displayObject.opaqueBackground == null && displayObject.__graphics == null) return;
		if (!displayObject.__renderable || !displayObject.__hasWorldAlpha()) return;

		if (displayObject.opaqueBackground != null)
		{
			renderer.__setBlendMode(NORMAL);
			renderer.__pushMaskObject(displayObject);
			renderBackground(displayObject, renderer);
			renderer.__popMaskObject(displayObject);
		}

		if (displayObject.__graphics != null)
		{
			Context3DShape.render(displayObject, renderer);
		}
	}

	// The opaqueBackground is drawn as a quad of an opaque pixel, colored with its color. In 3D it is the box of the
	// content too, in its plane, as AIR 32 draws it.
	public static function renderBackground(displayObject:DisplayObject, renderer:OpenGLRenderer):Void
	{
		var context = renderer.__context3D;
		var bitmapData = Context3DMaskShader.opaqueBitmapData;
		var transform = Matrix.__pool.get();
		var isDrawn = false;

		if (displayObject.__renderTransform3D != null)
		{
			var rect = Rectangle.__pool.get();
			displayObject.__getBounds(rect, Matrix.__identity);
			transform.setTo(rect.width, 0, 0, rect.height, rect.x, rect.y);
			isDrawn = rect.width > 0 && rect.height > 0;
			Rectangle.__pool.release(rect);
		}
		else
		{
			isDrawn = renderer.__getBackgroundTransform(displayObject, transform);
		}

		if (!isDrawn)
		{
			Matrix.__pool.release(transform);
			return;
		}

		var color = displayObject.opaqueBackground;
		var colorTransform = ColorTransform.__pool.get();
		colorTransform.redMultiplier = 0;
		colorTransform.greenMultiplier = 0;
		colorTransform.blueMultiplier = 0;
		colorTransform.redOffset = (color >> 16) & 0xFF;
		colorTransform.greenOffset = (color >> 8) & 0xFF;
		colorTransform.blueOffset = color & 0xFF;

		var shader = renderer.__initDisplayShader(null);
		renderer.setShader(shader);
		renderer.applyBitmapData(bitmapData, false);
		if (displayObject.__renderTransform3D != null)
		{
			renderer.applyMatrix(renderer.__getMatrix3D(transform, displayObject));
		}
		else
		{
			var worldTransform = renderer.__worldTransform;
			renderer.__worldTransform = Matrix.__identity;
			renderer.applyMatrix(renderer.__getMatrix(transform, NEVER));
			renderer.__worldTransform = worldTransform;
		}
		// whatever the alpha of the object is
		renderer.applyAlpha(renderer.__worldAlpha > 0 ? 1 / renderer.__worldAlpha : 1);
		renderer.applyColorTransform(colorTransform);
		renderer.updateShader();

		var vertexBuffer = bitmapData.getVertexBuffer(context);
		if (shader.__position != null) context.setVertexBufferAt(shader.__position.index, vertexBuffer, 0, FLOAT_3);
		if (shader.__textureCoord != null) context.setVertexBufferAt(shader.__textureCoord.index, vertexBuffer, 3, FLOAT_2);
		context.drawTriangles(bitmapData.getIndexBuffer(context));

		#if gl_stats
		Context3DStats.incrementDrawCall(DrawCallContext.STAGE);
		#end

		renderer.__clearShader();

		ColorTransform.__pool.release(colorTransform);
		Matrix.__pool.release(transform);
	}

	public static function renderDrawable(displayObject:DisplayObject, renderer:OpenGLRenderer):Void
	{
		renderer.__updateCacheBitmap(displayObject, false);

		if (displayObject.__cacheBitmap != null && !displayObject.__isCacheBitmapRender)
		{
			Context3DBitmap.render(displayObject.__cacheBitmap, renderer);
		}
		else
		{
			Context3DDisplayObject.render(displayObject, renderer);
		}

		renderer.__renderEvent(displayObject);
	}

	public static function renderDrawableMask(displayObject:DisplayObject, renderer:OpenGLRenderer):Void
	{
		if (displayObject.__graphics != null)
		{
			// Context3DGraphics.renderMask (displayObject.__graphics, renderer);
			Context3DShape.renderMask(displayObject, renderer);
		}
	}

	public static inline function renderMask(displayObject:DisplayObject, renderer:OpenGLRenderer):Void
	{
		if (displayObject.opaqueBackground == null && displayObject.__graphics == null) return;

		if (displayObject.opaqueBackground != null
			&& !displayObject.__isCacheBitmapRender
			&& displayObject.width > 0
			&& displayObject.height > 0)
		{
			// var gl = renderer.__context.webgl;

			// TODO

			// var rect = Rectangle.__pool.get ();
			// rect.setTo (0, 0, displayObject.width, displayObject.height);
			// renderer.__pushMaskRect (rect, displayObject.__renderTransform);

			// var color:ARGB = (displayObject.opaqueBackground:ARGB);
			// gl.clearColor (color.r / 0xFF, color.g / 0xFF, color.b / 0xFF, 1);
			// gl.clear (gl.COLOR_BUFFER_BIT);

			// renderer.__popMaskRect ();
			// renderer.__popMaskObject (displayObject);

			// Rectangle.__pool.release (rect);
		}

		if (displayObject.__graphics != null)
		{
			Context3DShape.renderMask(displayObject, renderer);
		}
	}
}
#end
