package openfl.display._internal;

#if !flash
import openfl.display.DisplayObject;
import openfl.display.OpenGLRenderer;
#if gl_stats
import openfl.display._internal.stats.Context3DStats;
import openfl.display._internal.stats.DrawCallContext;
#end
import openfl.geom.Matrix;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display3D.Context3D)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.BitmapData)
@:access(openfl.display.Graphics)
@:access(openfl.display.Shader)
@:access(openfl.filters.BitmapFilter)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@SuppressWarnings("checkstyle:FieldDocComment")
class Context3DShape
{
	public static function render(shape:DisplayObject, renderer:OpenGLRenderer):Void
	{
		if (!shape.__renderable || !shape.__hasWorldAlpha()) return;

		var graphics = shape.__graphics;

		if (graphics != null)
		{
			renderer.__setBlendMode(shape.__worldBlendMode);
			renderer.__pushMaskObject(shape);
			// renderer.filterManager.pushObject (shape);

			Context3DGraphics.setDrawnAsMask(graphics, false);
			var tinted = !Context3DGraphics.isDrawnInHardware(graphics) && renderer.__updateTint(shape);
			Context3DGraphics.render(graphics, renderer);

			if (graphics.__bitmap != null && !graphics.__isDrawnInHardware && graphics.__visible)
			{
				var context = renderer.__context3D;

				var shader = renderer.__initDisplayShader(cast shape.__worldShader);
				renderer.setShader(shader);
				renderer.applyBitmapData(graphics.__bitmap, true);

				var matrix = Matrix.__pool.get();
				matrix.scale(1 / graphics.__bitmapScaleX, 1 / graphics.__bitmapScaleY);

				matrix.concat(graphics.__worldTransform);

				renderer.applyMatrix(getMatrix(shape, matrix, renderer));

				Matrix.__pool.release(matrix);

				// the alpha of the renderer is taken off again
				renderer.applyAlpha(tinted ? 1 / renderer.__worldAlpha : shape.__worldAlpha);
				renderer.applyColorTransform(tinted ? null : shape.__worldColorTransform);
				renderer.updateShader();

				var vertexBuffer = graphics.__bitmap.getVertexBuffer(context);
				if (shader.__position != null) context.setVertexBufferAt(shader.__position.index, vertexBuffer, 0, FLOAT_3);
				if (shader.__textureCoord != null) context.setVertexBufferAt(shader.__textureCoord.index, vertexBuffer, 3, FLOAT_2);
				var indexBuffer = graphics.__bitmap.getIndexBuffer(context);
				context.drawTriangles(indexBuffer);

				#if gl_stats
				Context3DStats.incrementDrawCall(DrawCallContext.STAGE);
				#end

				renderer.__clearShader();
			}

			// renderer.filterManager.popObject (shape);
			renderer.__popMaskObject(shape);
		}
	}

	// The matrix of the graphics bitmap, whose `transform` is in the Stage's space, or in the shape's own
	// space at the raster scale when the shape is drawn in 3D
	private static function getMatrix(shape:DisplayObject, transform:Matrix, renderer:OpenGLRenderer):Array<Float>
	{
		if (shape.__renderTransform3D == null)
		{
			return renderer.__getMatrix(transform, AUTO);
		}

		var scale = shape.__graphics.__renderScale3D;
		var matrix = Matrix.__pool.get();
		matrix.copyFrom(transform);
		matrix.scale(1 / scale.a, 1 / scale.d);
		var values = renderer.__getMatrix3D(matrix, shape);
		Matrix.__pool.release(matrix);
		return values;
	}

	public static function renderMask(shape:DisplayObject, renderer:OpenGLRenderer):Void
	{
		var graphics = shape.__graphics;

		if (graphics != null)
		{
			GraphicsTint.clear(graphics);
			Context3DGraphics.renderMask(graphics, renderer);

			if (graphics.__bitmap != null && !graphics.__isDrawnInHardware)
			{
				var context = renderer.__context3D;

				// A mask has whole pixels only, and those at its edges are in it when it covers half of them
				var shader = shape.__drawableType == TEXT_FIELD ? renderer.__maskShader : renderer.__shapeMaskShader;
				renderer.setShader(shader);
				renderer.applyBitmapData(graphics.__bitmap, true);
				renderer.applyMatrix(getMatrix(shape, graphics.__worldTransform, renderer));
				renderer.updateShader();

				var vertexBuffer = graphics.__bitmap.getVertexBuffer(context);
				if (shader.__position != null) context.setVertexBufferAt(shader.__position.index, vertexBuffer, 0, FLOAT_3);
				if (shader.__textureCoord != null) context.setVertexBufferAt(shader.__textureCoord.index, vertexBuffer, 3, FLOAT_2);
				var indexBuffer = graphics.__bitmap.getIndexBuffer(context);
				context.drawTriangles(indexBuffer);

				#if gl_stats
				Context3DStats.incrementDrawCall(DrawCallContext.STAGE);
				#end

				renderer.__clearShader();
			}
		}
	}
}
#end
