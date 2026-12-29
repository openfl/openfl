package openfl.display._internal;

#if !flash
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.DisplayObjectRenderer;
import openfl.display.DisplayObjectShader;
import openfl.display.OpenGLRenderer;
import openfl.display.Shader;
import openfl.display.SimpleButton;
import openfl.display.Stage;
import openfl.display3D.Context3D;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Transform;
#if lime
import openfl.display3D.Context3DClearMask;
#if (js && html5)
import lime._internal.graphics.ImageCanvasUtil;
import openfl.display.CanvasRenderer;
#elseif lime_cairo
import lime.graphics.cairo.Cairo;
import openfl.display.CairoRenderer;
#end
#end

/**
	The mask of an object that is drawn through a bitmap, where it takes more
	than to clip that bitmap when it is drawn:

	- Filters come after the mask in Flash, so that a shadow follows its edge.
	  The object is masked in its bitmap, before the filters.
	- Where the mask is drawn through a bitmap as well, its alpha counts. The
	  bitmap is multiplied by it. Any other mask cuts at the edges of its fills.

	There is one of these for each such object, as it keeps the bitmaps.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime.graphics.ImageBuffer)
@:access(openfl.display3D.textures.TextureBase)
@:access(openfl.display3D.Context3D)
@:access(openfl.display.BitmapData)
@:access(openfl.display.CairoRenderer)
@:access(openfl.display.CanvasRenderer)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.DisplayObjectContainer)
@:access(openfl.display.DisplayObjectRenderer)
@:access(openfl.display.OpenGLRenderer)
@:access(openfl.display.Shader)
@:access(openfl.display.SimpleButton)
@:access(openfl.display.Stage)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Transform)
@SuppressWarnings("checkstyle:FieldDocComment")
class CacheBitmapMask
{
	private static var __copyShader:DisplayObjectShader;
	private static var __maskShader:MaskShader;

	/**
		Whether the mask has changed since the object was drawn with it.
	**/
	public var isDirty:Bool;

	private var alpha:BitmapData;
	private var context:Context3D;
	private var height:Int;
	private var isAlpha:Bool;
	private var isBeforeFilters:Bool;
	private var isDrawing:Bool;
	private var isUsed:Bool;
	private var mask:DisplayObject;
	private var place:Matrix;
	private var renderer:DisplayObjectRenderer;
	private var result:BitmapData;
	private var source:BitmapData;
	private var width:Int;

	private function new()
	{
		place = new Matrix();
	}

	/**
		To be called before the bitmap of an object is updated. Returns whether
		it has to be drawn again because of the mask that is in it.
	**/
	public static function begin(object:DisplayObject, parent:DisplayObjectRenderer):Bool
	{
		var cacheMask = object.__cacheBitmapMask;

		if (cacheMask == null)
		{
			if (object.__mask == null) return false;
		}
		else
		{
			if (cacheMask.isDrawing) return false;
			cacheMask.restore(object);
		}

		var wasBeforeFilters = cacheMask != null && cacheMask.isBeforeFilters;
		var isAlpha = hasAlpha(object, parent);
		var isBeforeFilters = #if openfl_disable_filters false #else object.__filters != null && isSupported(object, parent) #end;

		if (!isAlpha && !isBeforeFilters)
		{
			if (cacheMask != null) cacheMask.isUsed = cacheMask.isAlpha = cacheMask.isBeforeFilters = false;
			return wasBeforeFilters;
		}

		if (cacheMask == null) cacheMask = object.__cacheBitmapMask = new CacheBitmapMask();

		var isChanged = wasBeforeFilters != isBeforeFilters;

		if (isBeforeFilters)
		{
			var mask = object.__mask;
			var matrix = Matrix.__pool.get();
			matrix.copyFrom(object.__renderTransform);
			matrix.invert();
			__multiply(mask.__renderTransform, matrix);

			if (cacheMask.isDirty || cacheMask.mask != mask || cacheMask.isAlpha != isAlpha || !isNear(cacheMask.place, matrix))
			{
				isChanged = true;
				// Changes are noticed only where the parts of the mask are clean after they are drawn, as on the stage
				cacheMask.isDirty = object.stage == null;
				cacheMask.mask = mask;
				cacheMask.place.copyFrom(matrix);
			}

			Matrix.__pool.release(matrix);
		}

		cacheMask.isAlpha = isAlpha;
		cacheMask.isBeforeFilters = isBeforeFilters;
		cacheMask.isUsed = true;
		return isChanged;
	}

	/**
		To be called when the object is drawn into its bitmap, before the
		filters. `renderer` is the one it was drawn with.
	**/
	public static function apply(object:DisplayObject, renderer:DisplayObjectRenderer):Void
	{
		var cacheMask = object.__cacheBitmapMask;
		if (cacheMask == null || !cacheMask.isBeforeFilters || cacheMask.isDrawing) return;

		#if lime
		if (cacheMask.isAlpha)
		{
			cacheMask.multiply(object, renderer, object.__cacheBitmapData, renderer.__worldTransform, true);
		}
		#end
	}

	/**
		To be called when the bitmap of the object is ready to be drawn, so that
		it is drawn without a mask if it has the mask in it.
	**/
	public static function end(object:DisplayObject, parent:DisplayObjectRenderer):Void
	{
		var cacheMask = object.__cacheBitmapMask;
		if (cacheMask == null || cacheMask.isDrawing) return;

		var cacheBitmap = object.__cacheBitmap;

		if (!cacheMask.isUsed || cacheBitmap == null || cacheBitmap.__bitmapData == null)
		{
			remove(object);
			return;
		}

		#if lime
		if (!cacheMask.isBeforeFilters)
		{
			var matrix = Matrix.__pool.get();
			matrix.copyFrom(cacheBitmap.__renderTransform);
			matrix.invert();
			cacheMask.source = cacheBitmap.__bitmapData;
			cacheMask.multiply(object, parent, cacheMask.source, matrix, false);
			cacheBitmap.__bitmapData = cacheMask.result;
			Matrix.__pool.release(matrix);
		}
		#end

		// not with the setter, as the mask is still one
		cacheBitmap.__hasClippingLayer = false;
		cacheBitmap.__mask = null;
	}

	/**
		Whether a renderer has to clip to the mask of an object.
	**/
	public static function isClip(object:DisplayObject):Bool
	{
		if (object.__mask == null) return false;

		var cacheMask = object.__cacheBitmapMask;
		var isUsed = cacheMask != null && cacheMask.isUsed;

		if (object.__isCacheBitmapRender) return isUsed && cacheMask.isBeforeFilters && !cacheMask.isAlpha;
		return !isUsed || object.__cacheBitmap == null;
	}

	/**
		Frees what is kept for the object.
	**/
	public static function remove(object:DisplayObject):Void
	{
		var cacheMask = object.__cacheBitmapMask;
		if (cacheMask == null) return;

		cacheMask.restore(object);
		cacheMask.dispose();
		object.__cacheBitmapMask = null;
	}

	/**
		Whether the mask masks by its alpha, as it does in Flash where it and the
		object are both drawn through a bitmap.
	**/
	public static function hasAlpha(object:DisplayObject, parent:DisplayObjectRenderer):Bool
	{
		var mask = object.__mask;
		if (mask == null || !object.cacheAsBitmap || !mask.cacheAsBitmap || !isSupported(object, parent)) return false;

		#if !(lime_cairo || (js && html5))
		if (parent.__type != OPENGL) return false;
		#end

		// It counts only where both are in the same display list
		var root = object;
		while (root.parent != null)
		{
			root = root.parent;
			if (root == mask) return false;
		}

		var maskRoot = mask;
		while (maskRoot.parent != null)
		{
			maskRoot = maskRoot.parent;
		}

		return root == maskRoot;
	}

	// The layers of a timeline always clip, the bitmap of an object in 3D lies in the plane of the object and the mask
	// does not, and the elements of a page are clipped with styles
	private static inline function isSupported(object:DisplayObject, parent:DisplayObjectRenderer):Bool
	{
		return object.__mask != null && !object.__hasClippingLayer && parent.__type != DOM && object.__renderTransform3D == null
			&& object.__mask.__renderTransform3D == null;
	}

	// Where an object lies does not come out the same to the last digit when its parent moves
	private static function isNear(a:Matrix, b:Matrix):Bool
	{
		return Math.abs(a.a - b.a) < 0.0001 && Math.abs(a.b - b.b) < 0.0001 && Math.abs(a.c - b.c) < 0.0001 && Math.abs(a.d - b.d) < 0.0001
			&& Math.abs(a.tx - b.tx) < 0.001 && Math.abs(a.ty - b.ty) < 0.001;
	}

	// Sets `second` to the matrix that applies `first` and then `second`
	private static function __multiply(first:Matrix, second:Matrix):Void
	{
		var matrix = Matrix.__pool.get();
		matrix.copyFrom(first);
		matrix.concat(second);
		second.copyFrom(matrix);
		Matrix.__pool.release(matrix);
	}

	private function dispose():Void
	{
		// With the context lost the textures are gone, and their ids may be those of new ones
		if (context != null && context.__stage.context3D == context)
		{
			var contextStage = context.__stage.__beginContext();
			alpha.__texture.dispose();
			result.__texture.dispose();
			Stage.__endContext(contextStage);
		}

		alpha = null;
		context = null;
		renderer = null;
		result = null;
	}

	// Gives the object the bitmap that is not multiplied by the mask
	private function restore(object:DisplayObject):Void
	{
		if (source == null) return;
		if (object.__cacheBitmap != null) object.__cacheBitmap.__bitmapData = source;
		source = null;
	}

	#if lime
	// Multiplies `bitmapData` by the alpha of the mask, into `result` or in place. `transform` leads from where the object
	// and its mask are drawn to the pixels of the bitmap.
	private function multiply(object:DisplayObject, parent:DisplayObjectRenderer, bitmapData:BitmapData, transform:Matrix, inPlace:Bool):Void
	{
		var context = parent.__type == OPENGL ? (cast parent : OpenGLRenderer).__context3D : null;

		if (alpha == null || this.context != context || width != bitmapData.width || height != bitmapData.height)
		{
			dispose();
			this.context = context;
			width = bitmapData.width;
			height = bitmapData.height;
			alpha = createBitmapData();
			result = createBitmapData();
			renderer = createRenderer();
			renderer.__cacheBitmapsAtDrawScale = true;
			renderer.__worldTransform = new Matrix();
		}

		renderer.__allowSmoothing = parent.__allowSmoothing;
		renderer.__pixelRatio = parent.__pixelRatio;
		renderer.__stage = parent.__stage;

		isDrawing = true;

		if (context != null)
		{
			multiplyInHardware(object, cast parent, bitmapData, transform, inPlace);
		}
		else
		{
			multiplyInSoftware(object, bitmapData, transform, inPlace);
		}

		isDrawing = false;
	}

	private function multiplyInHardware(object:DisplayObject, parent:OpenGLRenderer, bitmapData:BitmapData, transform:Matrix, inPlace:Bool):Void
	{
		var renderer:OpenGLRenderer = cast this.renderer;
		var state = context.__state;
		var target = state.renderToTexture;
		var targetDepthStencil = state.renderToTextureDepthStencil;
		var targetAntiAlias = state.renderToTextureAntiAlias;
		var targetSurfaceSelector = state.renderToTextureSurfaceSelector;
		var blendMode = parent.__blendMode;

		parent.__suspendClipAndMask();

		context.setRenderToTexture(alpha.__texture, true);
		context.clear(0, 0, 0, 0, 0, 0, Context3DClearMask.COLOR);
		renderer.__setRenderTarget(alpha);
		renderer.__copyShader(parent);
		drawMask(object.__mask, transform, function(mask) alpha.__drawGL(mask, renderer));

		if (__maskShader == null) __maskShader = new MaskShader();
		#if !macro // where shaders do not have the fields of their sources
		__maskShader.source.input = bitmapData;
		__maskShader.alpha.input = alpha;
		Context3DShaderRunner.run(context, __maskShader, result.__texture, width, height);
		__maskShader.source.input = null;
		__maskShader.alpha.input = null;
		#end

		if (inPlace)
		{
			if (__copyShader == null)
			{
				__copyShader = new DisplayObjectShader();
				__copyShader.__init();
			}

			__copyShader.__texture.input = result;
			Context3DShaderRunner.run(context, __copyShader, bitmapData.getTexture(context), width, height);
			__copyShader.__texture.input = null;
		}

		// null is the window
		context.setRenderToTexture(target, targetDepthStencil, targetAntiAlias, targetSurfaceSelector);

		// They share a context, so its blend factors are set again also when the mode is the same as before
		parent.__blendMode = null;
		parent.__setBlendMode(blendMode != null ? blendMode : NORMAL);
		parent.__copyShader(renderer);
		parent.__resumeClipAndMask(renderer);
		parent.setViewport();
	}

	private function multiplyInSoftware(object:DisplayObject, bitmapData:BitmapData, transform:Matrix, inPlace:Bool):Void
	{
		var output = inPlace ? bitmapData : result;
		alpha.fillRect(alpha.rect, 0);

		#if (js && html5)
		drawMask(object.__mask, transform, function(mask) alpha.__drawCanvas(mask, cast renderer));

		ImageCanvasUtil.convertToCanvas(bitmapData.image);
		var canvas = output.image.buffer.__srcContext;
		canvas.save();
		canvas.setTransform(1, 0, 0, 1, 0, 0);
		canvas.globalAlpha = 1;
		if (!inPlace)
		{
			canvas.globalCompositeOperation = "copy";
			canvas.drawImage(bitmapData.image.buffer.src, 0, 0);
		}
		canvas.globalCompositeOperation = "destination-in";
		canvas.drawImage(alpha.image.buffer.src, 0, 0);
		canvas.restore();
		output.image.buffer.__srcImageData = null;
		output.image.buffer.data = null;
		#elseif lime_cairo
		drawMask(object.__mask, transform, function(mask) alpha.__drawCairo(mask, cast renderer));

		var cairo = new Cairo(output.getSurface());
		if (!inPlace)
		{
			cairo.setOperator(SOURCE);
			cairo.setSourceSurface(bitmapData.getSurface(), 0, 0);
			cairo.paint();
		}
		cairo.setOperator(DEST_IN);
		cairo.setSourceSurface(alpha.getSurface(), 0, 0);
		cairo.paint();
		cairo.target.flush();
		#end

		output.image.dirty = true;
		output.image.version++;
	}

	// Draws the mask as an object that is no mask, with its own alpha and color transform but not those of what it is in
	private function drawMask(mask:DisplayObject, transform:Matrix, draw:DisplayObject->Void):Void
	{
		var isVisible = mask.__visible;
		mask.__isMask = false;
		mask.__visible = true;

		// Its own transform is not in what is drawn, but the place of its scrollRect is
		var matrix = Matrix.__pool.get();
		matrix.copyFrom(mask.__renderTransform);
		if (mask.__hasClippingScrollRect()) matrix.__translateTransformed(mask.__scrollRect.x, mask.__scrollRect.y);
		renderer.__worldTransform.copyFrom(transform);
		__multiply(matrix, renderer.__worldTransform);
		Matrix.__pool.release(matrix);

		if (mask.__objectTransform != null)
		{
			mask.__worldColorTransform.__copyFrom(mask.__objectTransform.__colorTransform);
		}
		else
		{
			mask.__worldColorTransform.__identity();
		}
		mask.__updateWorldAlpha(mask.__getAlphaMultiplier());
		mask.__worldBlendMode = NORMAL;
		mask.__worldShader = mask.__shader;
		mask.__worldScale9Grid = mask.__scale9Grid;
		BitmapData.__updateTransformsInOwnSpace(mask);

		renderer.__setBlendMode(NORMAL);
		draw(mask);
		if (renderer.__stage != null) mask.__renderDirty = false;

		mask.__isMask = true;
		mask.__visible = isVisible;
		mask.__update(false, true);
	}

	private function createBitmapData():BitmapData
	{
		return context != null ? BitmapData.fromTexture(context.createRectangleTexture(width, height, BGRA, false)) : new BitmapData(width, height, true, 0);
	}

	private function createRenderer():DisplayObjectRenderer
	{
		if (context != null) return new OpenGLRenderer(context, alpha);

		#if (js && html5)
		ImageCanvasUtil.convertToCanvas(alpha.image);
		ImageCanvasUtil.convertToCanvas(result.image);
		return new CanvasRenderer(alpha.image.buffer.__srcContext);
		#elseif lime_cairo
		return new CairoRenderer(new Cairo(alpha.getSurface()));
		#else
		return null;
		#end
	}
	#end
}

private class MaskShader extends Shader
{
	@:glFragmentSource("varying vec2 openfl_TextureCoordv;

		uniform sampler2D source;
		uniform sampler2D alpha;

		void main(void) {

			gl_FragColor = texture2D(source, openfl_TextureCoordv) * texture2D(alpha, openfl_TextureCoordv).a;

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
