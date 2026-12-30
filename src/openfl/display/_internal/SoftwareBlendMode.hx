package openfl.display._internal;

#if !flash
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectRenderer;
import openfl.display.SimpleButton;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if lime
#if (js && html5)
import lime._internal.graphics.ImageCanvasUtil;
import openfl.display.CanvasRenderer;
#elseif lime_cairo
import lime.graphics.cairo.Cairo;
import lime.graphics.cairo.CairoImageSurface;
import lime.graphics.cairo.CairoOperator;
import openfl.display.CairoRenderer;
#end
#end

/**
	Draws a display object with a blend mode in software, where that takes more
	than to draw the object with another operator: Cairo and a canvas have none for
	`ALPHA`, `INVERT` and `SUBTRACT`, and an object that draws more than once at the
	same place is drawn into a bitmap first, as it is blended as a whole.

	There is one of these for each such object, as it keeps the bitmaps.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime.graphics.ImageBuffer)
@:access(openfl.display.Bitmap)
@:access(openfl.display.BitmapData)
@:access(openfl.display.CairoRenderer)
@:access(openfl.display.CanvasRenderer)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.DisplayObjectRenderer)
@:access(openfl.display.SimpleButton)
@:access(openfl.display.Stage)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
class SoftwareBlendMode
{
	// Sizes are rounded up to this, as a new size takes new bitmaps and the edges of an object that moves
	// or turns change by a pixel all the time
	private static inline var SIZE_STEP:Int = 32;

	private var back:BitmapData;
	private var coverage:BitmapData;
	private var front:BitmapData;
	private var height:Int;
	private var renderer:SoftwareRenderer;
	private var width:Int;
	private var x:Int;
	private var y:Int;

	private function new(width:Int, height:Int)
	{
		this.width = width;
		this.height = height;

		front = new BitmapData(width, height, true, 0);
		renderer = createRenderer(front);
		renderer.__isGroup = true;
		renderer.__worldColorTransform = new ColorTransform();
		renderer.__worldTransform = new Matrix();
	}

	/**
		Draws `object` with its blend mode, which is not `NORMAL`. Returns false if
		this object is to be drawn as any other.
	**/
	public static function render(object:DisplayObject, parentRenderer:DisplayObjectRenderer):Bool
	{
		#if (lime && ((js && html5) || lime_cairo))
		if (!object.__renderable || !object.__hasWorldAlpha()) return false;

		var parent:SoftwareRenderer = cast parentRenderer;
		var isDrawn = false;

		switch (object.__worldBlendMode)
		{
			case SHADER:
				return false;

			case ALPHA, ERASE:
				// They change the alpha of what is behind, and a window has none
				if (parent.__isOpaque()) return true;
				if (object.__worldBlendMode == ERASE && !parent.__isBlendedAsWhole(object)) return false;

			case INVERT, SUBTRACT:

			default:
				if (!parent.__isBlendedAsWhole(object)) return false;
		}

		#if (js && html5)
		var targetWidth = parent.context.canvas.width;
		var targetHeight = parent.context.canvas.height;
		#else
		var target:CairoImageSurface = cast parent.cairo.target;
		var targetWidth = target.width;
		var targetHeight = target.height;
		#end

		var area = Rectangle.__pool.get();
		area.setTo(0, 0, targetWidth, targetHeight);
		parent.__getDrawnArea(object, area);

		if (area.width > 0 && area.height > 0)
		{
			var width = Std.int(Math.min(targetWidth, Math.ceil(area.width / SIZE_STEP) * SIZE_STEP));
			var height = Std.int(Math.min(targetHeight, Math.ceil(area.height / SIZE_STEP) * SIZE_STEP));
			var blend = object.__softwareBlendMode;

			if (blend == null || blend.width != width || blend.height != height)
			{
				blend = object.__softwareBlendMode = new SoftwareBlendMode(width, height);
			}

			blend.x = Std.int(Math.min(area.x, targetWidth - width));
			blend.y = Std.int(Math.min(area.y, targetHeight - height));
			isDrawn = blend.draw(object, parent);
		}

		Rectangle.__pool.release(area);
		return isDrawn;
		#else
		return false;
		#end
	}

	#if (lime && ((js && html5) || lime_cairo))
	private function draw(object:DisplayObject, parent:SoftwareRenderer):Bool
	{
		var blendMode = object.__worldBlendMode;

		drawFront(object, parent);

		switch (blendMode)
		{
			case ALPHA, INVERT, SUBTRACT:
				if (blendMode == ALPHA) drawCoverage(object);

				copyBack(parent);
				if (!blendPixels(blendMode, parent.__isGroup)) return false;
				drawResult(parent, back, null);

			default:
				drawResult(parent, front, blendMode);
		}

		return true;
	}

	// Draws the object alone, with its alpha, color transform and filters
	private function drawFront(object:DisplayObject, parent:SoftwareRenderer):Void
	{
		var isWhole = parent.__isColoredAsWhole(object);

		renderer.__allowSmoothing = parent.__allowSmoothing;
		renderer.__cacheBitmapsAtDrawScale = parent.__cacheBitmapsAtDrawScale;
		renderer.__pixelRatio = parent.__pixelRatio;
		renderer.__roundPixels = parent.__roundPixels;
		renderer.__stage = parent.__stage;
		renderer.__worldTransform.copyFrom(parent.__worldTransform);
		renderer.__worldTransform.translate(-x, -y);

		var worldColorTransform:ColorTransform = null;

		if (isWhole)
		{
			renderer.__worldAlpha = 1 / object.__worldAlpha;
			worldColorTransform = renderer.__enterOwnColors(object);
		}
		else
		{
			renderer.__worldAlpha = parent.__worldAlpha;

			if (parent.__worldColorTransform != null)
			{
				renderer.__worldColorTransform.__copyFrom(parent.__worldColorTransform);
			}
			else
			{
				renderer.__worldColorTransform.__identity();
			}
		}

		clear(front);

		// The object is blended as a whole, and nothing is behind it here
		var worldBlendMode = object.__worldBlendMode;
		object.__worldBlendMode = NORMAL;
		renderer.__setBlendMode(NORMAL);
		#if (js && html5)
		front.__drawCanvas(object, renderer);
		#else
		front.__drawCairo(object, renderer);
		#end
		object.__worldBlendMode = worldBlendMode;

		if (isWhole)
		{
			renderer.__leaveOwnColors(object, worldColorTransform);

			var colorTransform = ColorTransform.__pool.get();
			colorTransform.__copyFrom(parent.__getColorTransform(object.__worldColorTransform));
			colorTransform.alphaMultiplier = parent.__getAlpha(object.__worldAlpha);
			if (!colorTransform.__isDefault(false)) front.colorTransform(front.rect, colorTransform);
			ColorTransform.__pool.release(colorTransform);
		}
	}

	// Draws the part of each pixel that the object covers, however clear it is there
	private function drawCoverage(object:DisplayObject):Void
	{
		if (coverage == null) coverage = new BitmapData(width, height, true, 0);
		clear(coverage);

		var renderer = createRenderer(coverage);
		renderer.__allowSmoothing = this.renderer.__allowSmoothing;
		renderer.__worldTransform = this.renderer.__worldTransform;
		cover(object, renderer);

		#if (js && html5)
		dropPixels(coverage);
		#end
	}

	private function cover(object:DisplayObject, renderer:SoftwareRenderer):Void
	{
		if (!object.__renderable || !object.__hasWorldAlpha()) return;

		renderer.__pushMaskObject(object);

		if (object.__cacheBitmap != null)
		{
			fill(object.__cacheBitmap, renderer);
		}
		else
		{
			switch (object.__drawableType)
			{
				case SPRITE:
					fill(object, renderer);

					for (child in object.__children)
					{
						cover(child, renderer);
					}

				case SIMPLE_BUTTON:
					var button:SimpleButton = cast object;
					if (button.__currentState != null) cover(button.__currentState, renderer);

				case TILEMAP:
					// The alpha of the tiles, as they have no mask of their own, without that of the Tilemap
					var worldAlpha = object.__worldAlpha;
					object.__worldAlpha = 1;
					SoftwareTilemap.render(cast object, renderer);
					object.__worldAlpha = worldAlpha;

				default:
					fill(object, renderer);
			}
		}

		renderer.__popMaskObject(object);
	}

	private function fill(object:DisplayObject, renderer:SoftwareRenderer):Void
	{
		#if (js && html5)
		var context = renderer.context;
		renderer.setTransform(object.__renderTransform, context);
		context.beginPath();
		#else
		var cairo = renderer.cairo;
		renderer.applyMatrix(object.__renderTransform, cairo);
		cairo.newPath();
		#end

		if (object.__drawableType == SPRITE)
		{
			// without its children
			SoftwareDisplayObject.renderDrawableMask(object, renderer);
		}
		else
		{
			renderer.__renderDrawableMask(object);
		}

		#if (js && html5)
		context.fillStyle = "#000000";
		context.fill();
		#else
		cairo.setSourceRGB(0, 0, 0);
		cairo.fill();
		#end
	}

	// Copies what is behind the object, which is all that was drawn before it
	private function copyBack(parent:SoftwareRenderer):Void
	{
		if (back == null) back = new BitmapData(width, height, true, 0);
		clear(back);

		#if (js && html5)
		var context = back.image.buffer.__srcContext;
		context.setTransform(1, 0, 0, 1, 0, 0);
		context.drawImage(parent.context.canvas, -x, -y);
		dropPixels(back);
		#else
		var cairo = new Cairo(back.getSurface());
		cairo.setOperator(CairoOperator.SOURCE);
		cairo.setSourceSurface(parent.cairo.target, -x, -y);
		cairo.paint();
		#end
	}

	// Puts the colors that Flash's blend modes give in the place of what is behind the object. Returns false if the browser
	// does not let the pixels be read, as with an image of another site in them.
	private function blendPixels(blendMode:BlendMode, isGroup:Bool):Bool
	{
		#if (js && html5)
		try
		{
			ImageCanvasUtil.convertToData(front.image);
			ImageCanvasUtil.convertToData(back.image);
			if (blendMode == ALPHA) ImageCanvasUtil.convertToData(coverage.image);
		}
		catch (e:Dynamic)
		{
			return false;
		}
		#end

		var frontData = front.image.data;
		var backData = back.image.data;
		var coverageData = (blendMode == ALPHA ? coverage.image.data : null);

		for (i in 0...width * height)
		{
			var index = i * 4;
			var frontAlpha = frontData[index + 3];
			var backAlpha = backData[index + 3];

			if (blendMode == ALPHA)
			{
				// also where the object is transparent
				var kept = 255 - coverageData[index + 3] + frontAlpha;
				if (kept >= 255) continue;

				#if !(js && html5)
				for (channel in 0...3)
				{
					backData[index + channel] = divide(backData[index + channel] * kept);
				}
				#end
				backData[index + 3] = divide(backAlpha * kept);
				continue;
			}

			if (frontAlpha == 0) continue;

			if (isGroup && backAlpha == 0)
			{
				// As in Flash, an object is drawn as it is where the group it is in is still empty
				for (channel in 0...4)
				{
					backData[index + channel] = frontData[index + channel];
				}
				continue;
			}

			var alpha = (blendMode == SUBTRACT ? Std.int(Math.min(frontAlpha + backAlpha, 255)) : frontAlpha + backAlpha - divide(frontAlpha * backAlpha));

			for (channel in 0...3)
			{
				var color = frontData[index + channel];
				var colorBehind = backData[index + channel];

				#if (js && html5)
				// A canvas gives colors that are not multiplied by their alpha
				color = divide(color * frontAlpha);
				colorBehind = divide(colorBehind * backAlpha);
				#end

				if (blendMode == SUBTRACT)
				{
					color = (colorBehind > color ? colorBehind - color : 0);
				}
				else
				{
					color = divide(frontAlpha * (255 - colorBehind) + colorBehind * (255 - frontAlpha));
				}

				#if (js && html5)
				color = Std.int(Math.min(Math.round(color * 255 / alpha), 255));
				#end

				backData[index + channel] = color;
			}

			backData[index + 3] = alpha;
		}

		back.image.dirty = true;
		back.image.version++;
		return true;
	}

	private static inline function divide(value:Int):Int
	{
		return ((value + 128) * 257) >> 16;
	}

	// Draws the bitmap where it belongs, or puts it in the place of what is there without a blend mode
	private function drawResult(parent:SoftwareRenderer, bitmapData:BitmapData, blendMode:BlendMode):Void
	{
		if (blendMode != null) parent.__setBlendMode(blendMode);

		#if (js && html5)
		ImageCanvasUtil.convertToCanvas(bitmapData.image);
		var context = parent.context;
		context.save();
		context.setTransform(1, 0, 0, 1, 0, 0);
		context.beginPath();
		context.rect(x, y, width, height);
		context.clip();
		context.globalAlpha = 1;
		if (blendMode == null) context.globalCompositeOperation = "copy";
		context.drawImage(bitmapData.image.buffer.__srcCanvas, x, y);
		context.restore();
		#else
		var cairo = parent.cairo;
		cairo.save();
		cairo.identityMatrix();
		cairo.newPath();
		cairo.rectangle(x, y, width, height);
		cairo.clip();
		if (blendMode == null) cairo.setOperator(CairoOperator.SOURCE);
		cairo.setSourceSurface(bitmapData.getSurface(), x, y);
		cairo.paint();
		cairo.restore();
		#end
	}

	#if (js && html5)
	// The pixels that were read before are not those of the canvas anymore
	private static function dropPixels(bitmapData:BitmapData):Void
	{
		var image = bitmapData.image;
		image.buffer.__srcImageData = null;
		image.buffer.data = null;
		image.dirty = true;
		image.version++;
	}
	#end

	private function clear(bitmapData:BitmapData):Void
	{
		bitmapData.__fillRect(bitmapData.rect, 0, false);
		#if (js && html5)
		ImageCanvasUtil.convertToCanvas(bitmapData.image);
		#end
	}
	#end

	private static function createRenderer(bitmapData:BitmapData):SoftwareRenderer
	{
		#if (lime && js && html5)
		ImageCanvasUtil.convertToCanvas(bitmapData.image);
		return new CanvasRenderer(bitmapData.image.buffer.__srcContext);
		#elseif (lime && lime_cairo)
		return new CairoRenderer(new Cairo(bitmapData.getSurface()));
		#else
		return null;
		#end
	}
}

#if (lime && js && html5)
private typedef SoftwareDisplayObject = CanvasDisplayObject;
private typedef SoftwareRenderer = CanvasRenderer;
private typedef SoftwareTilemap = CanvasTilemap;
#elseif (lime && lime_cairo)
private typedef SoftwareDisplayObject = CairoDisplayObject;
private typedef SoftwareRenderer = CairoRenderer;
private typedef SoftwareTilemap = CairoTilemap;
#else
private typedef SoftwareRenderer = DisplayObjectRenderer;
#end
#end
