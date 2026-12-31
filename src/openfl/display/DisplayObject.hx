package openfl.display;

#if !flash
import openfl.accessibility.AccessibilityProperties;
import openfl.display._internal.CacheBitmapMask;
import openfl.display._internal.Context3DBlendShader;
import openfl.display._internal.Context3DShaderRunner;
import openfl.display._internal.IBitmapDrawableType;
import openfl.display._internal.SoftwareBlendMode;
import openfl.utils.ObjectPool;
import openfl.utils._internal.Lib;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.EventPhase;
import openfl.events.EventType;
import openfl.events.MouseEvent;
#if (!flash_doc_gen || air_doc_gen)
import openfl.desktop.NativeDragManager;
import openfl.events.NativeDragEvent;
#end
import openfl.events.RenderEvent;
import openfl.events.TouchEvent;
import openfl.filters.BitmapFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Matrix3D;
import openfl.geom.Orientation3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.geom.Transform;
import openfl.geom.Vector3D;
import openfl.ui.MouseCursor;
import openfl.Vector;
#if lime
import lime.graphics.cairo.Cairo;
#end
#if (js && html5)
import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
import js.html.CSSStyleDeclaration;
#end

/**
	The DisplayObject class is the base class for all objects that can be
	placed on the display list. The display list manages all objects displayed
	in openfl. Use the DisplayObjectContainer class to arrange the
	display objects in the display list. DisplayObjectContainer objects can
	have child display objects, while other display objects, such as Shape and
	TextField objects, are "leaf" nodes that have only parents and siblings, no
	children.

	The DisplayObject class supports basic functionality like the _x_
	and _y_ position of an object, as well as more advanced properties of
	the object such as its transformation matrix.

	DisplayObject is an abstract base class; therefore, you cannot call
	DisplayObject directly. Invoking `new DisplayObject()` throws an
	`ArgumentError` exception.

	All display objects inherit from the DisplayObject class.

	The DisplayObject class itself does not include any APIs for rendering
	content onscreen. For that reason, if you want create a custom subclass of
	the DisplayObject class, you will want to extend one of its subclasses that
	do have APIs for rendering content onscreen, such as the Shape, Sprite,
	Bitmap, SimpleButton, TextField, or MovieClip class.

	The DisplayObject class contains several broadcast events. Normally, the
	target of any particular event is a specific DisplayObject instance. For
	example, the target of an `added` event is the specific
	DisplayObject instance that was added to the display list. Having a single
	target restricts the placement of event listeners to that target and in
	some cases the target's ancestors on the display list. With broadcast
	events, however, the target is not a specific DisplayObject instance, but
	rather all DisplayObject instances, including those that are not on the
	display list. This means that you can add a listener to any DisplayObject
	instance to listen for broadcast events. In addition to the broadcast
	events listed in the DisplayObject class's Events table, the DisplayObject
	class also inherits two broadcast events from the EventDispatcher class:
	`activate` and `deactivate`.

	Some properties previously used in the ActionScript 1.0 and 2.0
	MovieClip, TextField, and Button classes (such as `_alpha`,
	`_height`, `_name`, `_width`,
	`_x`, `_y`, and others) have equivalents in the
	OpenFL DisplayObject class that are renamed so that they no
	longer begin with the underscore (_) character.

	For more information, see the "Display Programming" chapter of the
	_OpenFL Developer's Guide_.

	@event added            Dispatched when a display object is added to the
							display list. The following methods trigger this
							event:
							`DisplayObjectContainer.addChild()`,
							`DisplayObjectContainer.addChildAt()`.
	@event addedToStage     Dispatched when a display object is added to the on
							stage display list, either directly or through the
							addition of a sub tree in which the display object
							is contained. The following methods trigger this
							event:
							`DisplayObjectContainer.addChild()`,
							`DisplayObjectContainer.addChildAt()`.
	@event enterFrame       [broadcast event] Dispatched when the playhead is
							entering a new frame. If the playhead is not
							moving, or if there is only one frame, this event
							is dispatched continuously in conjunction with the
							frame rate. This event is a broadcast event, which
							means that it is dispatched by all display objects
							with a listener registered for this event.
	@event exitFrame        [broadcast event] Dispatched when the playhead is
							exiting the current frame. All frame scripts have
							been run. If the playhead is not moving, or if
							there is only one frame, this event is dispatched
							continuously in conjunction with the frame rate.
							This event is a broadcast event, which means that
							it is dispatched by all display objects with a
							listener registered for this event.
	@event frameConstructed [broadcast event] Dispatched after the constructors
							of frame display objects have run but before frame
							scripts have run. If the playhead is not moving, or
							if there is only one frame, this event is
							dispatched continuously in conjunction with the
							frame rate. This event is a broadcast event, which
							means that it is dispatched by all display objects
							with a listener registered for this event.
	@event removed          Dispatched when a display object is about to be
							removed from the display list. Two methods of the
							DisplayObjectContainer class generate this event:
							`removeChild()` and
							`removeChildAt()`.

							The following methods of a
							DisplayObjectContainer object also generate this
							event if an object must be removed to make room for
							the new object: `addChild()`,
							`addChildAt()`, and
							`setChildIndex()`.
	@event removedFromStage Dispatched when a display object is about to be
							removed from the display list, either directly or
							through the removal of a sub tree in which the
							display object is contained. Two methods of the
							DisplayObjectContainer class generate this event:
							`removeChild()` and
							`removeChildAt()`.

							The following methods of a
							DisplayObjectContainer object also generate this
							event if an object must be removed to make room for
							the new object: `addChild()`,
							`addChildAt()`, and
							`setChildIndex()`.
	@event render           [broadcast event] Dispatched when the display list
							is about to be updated and rendered. This event
							provides the last opportunity for objects listening
							for this event to make changes before the display
							list is rendered. You must call the
							`invalidate()` method of the Stage
							object each time you want a `render`
							event to be dispatched. `Render` events
							are dispatched to an object only if there is mutual
							trust between it and the object that called
							`Stage.invalidate()`. This event is a
							broadcast event, which means that it is dispatched
							by all display objects with a listener registered
							for this event.

							**Note:** This event is not dispatched if the
							display is not rendering. This is the case when the
							content is either minimized or obscured.

	@see [Display programming](https://books.openfl.org/openfl-developers-guide/display-programming/)
	@see [Basics of display programming](https://books.openfl.org/openfl-developers-guide/display-programming/basics-of-display-programming.html)
	@see [Core display classes](https://books.openfl.org/openfl-developers-guide/display-programming/core-display-classes.html)
	@see [Working with display objects](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/)
	@see [Adding display objects to the display list](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/adding-display-objects-to-the-display-list.html)
	@see [Traversing the display list](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/traversing-the-display-list.html)
	@see [Panning and scrolling display objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/panning-and-scrolling-display-objects.html)
	@see [Caching display objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/caching-display-objects.html)
	@see [Setting an opaque background](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/setting-an-opaque-background.html)
	@see [Applying blending modes](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/applying-blending-modes.html)
	@see [Adjusting display object colors](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/adjusting-displayobject-colors.html)
	@see [Handling events for display objects](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/handling-events-for-display-objects.html)
	@see [Choosing a display object subclass](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/choosing-a-displayobject-subclass.html)
	@see [Manipulating display objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/)
	@see [Animating objects](https://books.openfl.org/openfl-developers-guide/display-programming/animating-objects.html)
	@see [Loading display content dynamically](https://books.openfl.org/openfl-developers-guide/display-programming/loading-display-content-dynamically/)
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime.graphics.Image)
@:access(lime.graphics.ImageBuffer)
@:access(openfl.display3D._internal.Context3DState)
@:access(openfl.display._internal.Context3DGraphics)
@:access(openfl.events.Event)
@:access(openfl.display3D.Context3D)
@:access(openfl.display.Bitmap)
@:access(openfl.display.BitmapData)
@:access(openfl.display.DisplayObjectContainer)
@:access(openfl.display.Graphics)
@:access(openfl.display.Shader)
@:access(openfl.display.Stage)
@:access(openfl.filters.BitmapFilter)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Matrix3D)
@:access(openfl.geom.PerspectiveProjection)
@:access(openfl.geom.Point)
@:access(openfl.geom.Rectangle)
@:access(openfl.geom.Transform)
class DisplayObject extends EventDispatcher implements IBitmapDrawable #if (openfl_dynamic && haxe_ver < "4.0.0") implements Dynamic<DisplayObject> #end
{
	#if (openfl_enable_experimental_update_queue && !dom)
	@:noCompletion private static var updateQueue:Array<DisplayObject> = [];
	#end

	@:noCompletion private static var __boundsObject:DisplayObject;
	@:noCompletion private static var __boundsTarget:DisplayObject;
	@:noCompletion private static var __boundsClipped:Bool = false;
	@:noCompletion private static var __boundsOfVisible:Bool = false;
	@:noCompletion private static var __broadcastEvents:Map<String, Array<DisplayObject>> = new Map();
	// Whether any object was ever given a blend mode, so that programs without one look for none
	@:noCompletion private static var __hasBlendModes:Bool = false;
	@:noCompletion private static var __hitPoint:Point = new Point();
	@:noCompletion private static var __initStage:Stage;
	@:noCompletion private static var __instanceCount:Int = 0;

	@:noCompletion
	private static #if !js inline #end var __supportDOM:Bool #if !js = false #end;

	@:noCompletion private static var __tempStack:ObjectPool<Vector<DisplayObject>> = new ObjectPool<Vector<DisplayObject>>(function() return
		new Vector<DisplayObject>(), function(stack) stack.length = 0);

	/**
		The current accessibility options for this display object. If you modify the `accessibilityProperties`
		property or any of the fields within `accessibilityProperties`, you must call the
		`Accessibility.updateProperties()` method to make your changes take effect.

		**Note:** For an object created in the Flash authoring environment, the value of `accessibilityProperties`
		is prepopulated with any information you entered in the Accessibility panel for that object.

		_OpenFL target support:_ OpenFL has no connection to screen readers, so
		the property only holds the object.

		@throws IllegalOperationError It is set on the Stage (#2071).
	**/
	public var accessibilityProperties(get, set):AccessibilityProperties;

	/**
		Indicates the alpha transparency value of the object specified. Valid
		values are 0 (fully transparent) to 1 (fully opaque). The default value is 1.
		Display objects with `alpha` set to 0 _are_ active, even though they are invisible.

		@see [Fading objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/fading-objects.html)
	**/
	@:keep public var alpha(get, set):Float;

	/**
		A value from the BlendMode class that specifies which blend mode to use. A
		bitmap can be drawn internally in two ways. If you have a blend mode
		enabled or an external clipping mask, the bitmap is drawn by adding a
		bitmap-filled square shape to the vector render. If you attempt to set
		this property to an invalid value, Flash runtimes set the value to
		`BlendMode.NORMAL`.

		The `blendMode` property affects each pixel of the display
		object. Each pixel is composed of three constituent colors(red, green,
		and blue), and each constituent color has a value between 0x00 and 0xFF.
		Flash Player or Adobe AIR compares each constituent color of one pixel in
		the movie clip with the corresponding color of the pixel in the
		background. For example, if `blendMode` is set to
		`BlendMode.LIGHTEN`, Flash Player or Adobe AIR compares the red
		value of the display object with the red value of the background, and uses
		the lighter of the two as the value for the red component of the displayed
		color.

		The following table describes the `blendMode` settings. The
		BlendMode class defines string values you can use. The illustrations in
		the table show `blendMode` values applied to a circular display
		object (2) superimposed on another display object (1).

		![Square Number 1](/images/blendMode-0a.jpg)  ![Circle Number 2](/images/blendMode-0b.jpg)

		| BlendMode Constant | Illustration | Description |
		| --- | --- | --- |
		| `BlendMode.NORMAL` | ![blend mode NORMAL](/images/blendMode-1.jpg) | The display object appears in front of the background. Pixel values of the display object override those of the background. Where the display object is transparent, the background is visible. |
		| `BlendMode.LAYER` | ![blend mode LAYER](/images/blendMode-2.jpg) | Forces the creation of a transparency group for the display object. This means that the display object is pre-composed in a temporary buffer before it is processed further. This is done automatically if the display object is pre-cached using bitmap caching or if the display object is a display object container with at least one child object with a `blendMode` setting other than `BlendMode.NORMAL`. |
		| `BlendMode.MULTIPLY` | ![blend mode MULTIPLY](/images/blendMode-3.jpg) | Multiplies the values of the display object constituent colors by the colors of the background color, and then normalizes by dividing by 0xFF, resulting in darker colors. This setting is commonly used for shadows and depth effects.<br>For example, if a constituent color (such as red) of one pixel in the display object and the corresponding color of the pixel in the background both have the value 0x88, the multiplied result is 0x4840. Dividing by 0xFF yields a value of 0x48 for that constituent color, which is a darker shade than the color of the display object or the color of the background. |
		| `BlendMode.SCREEN` | ![blend mode SCREEN](/images/blendMode-4.jpg) | Multiplies the complement (inverse) of the display object color by the complement of the background color, resulting in a bleaching effect. This setting is commonly used for highlights or to remove black areas of the display object. |
		| `BlendMode.LIGHTEN` | ![blend mode LIGHTEN](/images/blendMode-5.jpg) | Selects the lighter of the constituent colors of the display object and the color of the background (the colors with the larger values). This setting is commonly used for superimposing type.<br>For example, if the display object has a pixel with an RGB value of 0xFFCC33, and the background pixel has an RGB value of 0xDDF800, the resulting RGB value for the displayed pixel is 0xFFF833 (because 0xFF > 0xDD, 0xCC < 0xF8, and 0x33 > 0x00 = 33). |
		| `BlendMode.DARKEN` | ![blend mode DARKEN](/images/blendMode-6.jpg) | Selects the darker of the constituent colors of the display object and the colors of the background (the colors with the smaller values). This setting is commonly used for superimposing type.<br>For example, if the display object has a pixel with an RGB value of 0xFFCC33, and the background pixel has an RGB value of 0xDDF800, the resulting RGB value for the displayed pixel is 0xDDCC00 (because 0xFF > 0xDD, 0xCC < 0xF8, and 0x33 > 0x00 = 33). |
		| `BlendMode.DIFFERENCE` | ![blend mode DIFFERENCE](/images/blendMode-7.jpg) | Compares the constituent colors of the display object with the colors of its background, and subtracts the darker of the values of the two constituent colors from the lighter value. This setting is commonly used for more vibrant colors.<br>For example, if the display object has a pixel with an RGB value of 0xFFCC33, and the background pixel has an RGB value of 0xDDF800, the resulting RGB value for the displayed pixel is 0x222C33 (because 0xFF - 0xDD = 0x22, 0xF8 - 0xCC = 0x2C, and 0x33 - 0x00 = 0x33). |
		| `BlendMode.ADD` | ![blend mode ADD](/images/blendMode-8.jpg) | Adds the values of the constituent colors of the display object to the colors of its background, applying a ceiling of 0xFF. This setting is commonly used for animating a lightening dissolve between two objects.<br>For example, if the display object has a pixel with an RGB value of 0xAAA633, and the background pixel has an RGB value of 0xDD2200, the resulting RGB value for the displayed pixel is 0xFFC833 (because 0xAA + 0xDD > 0xFF, 0xA6 + 0x22 = 0xC8, and 0x33 + 0x00 = 0x33). |
		| `BlendMode.SUBTRACT` | ![blend mode SUBTRACT](/images/blendMode-9.jpg) | Subtracts the values of the constituent colors in the display object from the values of the background color, applying a floor of 0. This setting is commonly used for animating a darkening dissolve between two objects.<br>For example, if the display object has a pixel with an RGB value of 0xAA2233, and the background pixel has an RGB value of 0xDDA600, the resulting RGB value for the displayed pixel is 0x338400 (because 0xDD - 0xAA = 0x33, 0xA6 - 0x22 = 0x84, and 0x00 - 0x33 < 0x00). |
		| `BlendMode.INVERT` | ![blend mode INVERT](/images/blendMode-10.jpg) | Inverts the background. |
		| `BlendMode.ALPHA` | ![blend mode ALPHA](/images/blendMode-11.jpg) | Applies the alpha value of each pixel of the display object to the background. This requires the `blendMode` setting of the parent display object to be set to `BlendMode.LAYER`. For example, in the illustration, the parent display object, which is a white background, has `blendMode = BlendMode.LAYER`. |
		| `BlendMode.ERASE` | ![blend mode ERASE](/images/blendMode-12.jpg) | Erases the background based on the alpha value of the display object. This requires the `blendMode` of the parent display object to be set to `BlendMode.LAYER`. For example, in the illustration, the parent display object, which is a white background, has `blendMode = BlendMode.LAYER`. |
		| `BlendMode.OVERLAY` | ![blend mode OVERLAY](/images/blendMode-13.jpg) | Adjusts the color of each pixel based on the darkness of the background. If the background is lighter than 50% gray, the display object and background colors are screened, which results in a lighter color. If the background is darker than 50% gray, the colors are multiplied, which results in a darker color. This setting is commonly used for shading effects. |
		| `BlendMode.HARDLIGHT` | ![blend mode HARDLIGHT](/images/blendMode-14.jpg) | Adjusts the color of each pixel based on the darkness of the display object. If the display object is lighter than 50% gray, the display object and background colors are screened, which results in a lighter color. If the display object is darker than 50% gray, the colors are multiplied, which results in a darker color. This setting is commonly used for shading effects. |
		| `BlendMode.SHADER` | N/A | Adjusts the color using a custom shader routine. The shader that is used is specified as the Shader instance assigned to the blendShader property. Setting the blendShader property of a display object to a Shader instance automatically sets the display object's `blendMode` property to `BlendMode.SHADER`. If the `blendMode` property is set to `BlendMode.SHADER` without first setting the `blendShader` property, the `blendMode` property is set to `BlendMode.NORMAL`. Not supported under GPU rendering. |

		@see [Applying blending modes](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/applying-blending-modes.html)
	**/
	public var blendMode(get, set):BlendMode;

	/**
		Sets a shader that blends this object with what is behind it. Setting it
		also sets `blendMode` to `BlendMode.SHADER`. If you change `blendMode`
		afterward, you can set it back to `BlendMode.SHADER` to use the same
		shader again.

		The shader must have at least two inputs, which you do not set: the
		first one is what is behind the object, and the second one is the
		object, with its children, alpha, color transform and filters. If it has
		more inputs, set the `input` property of each of those.

		The shader runs for each pixel that the object covers, and its result
		replaces what is there, alpha included. Where an edge covers a part of a
		pixel, that part is replaced. All of the bitmap is replaced for a Bitmap,
		for an object with `cacheAsBitmap` and for one with filters. The colors
		are multiplied by their alpha, both those the shader gets and those it
		gives.

		The shader is copied when you set this property. Changes you make to it
		afterward, to a parameter for example, are not used until you set the
		property again.

		**OpenFL target support:** The shader is GLSL, and runs where OpenGL or
		WebGL draws the display list. Its inputs are the `sampler2D` uniforms in
		the order of the source. It takes several draw calls, and a copy of what
		is behind. The software renderers, which also draw into a BitmapData that
		is `readable`, do not run it: they draw the object as with
		`BlendMode.NORMAL`.

		@throws TypeError     When the shader is `null` or has no program.
		@throws ArgumentError When the shader has fewer than two inputs, or one
							  after the second is not set.
	**/
	public var blendShader(never, set):Shader;

	/**
		All vector data for a display object that has a cached bitmap is drawn
		to the bitmap instead of the main display. If
		`cacheAsBitmapMatrix` is null or unsupported, the bitmap is
		then copied to the main display as unstretched, unrotated pixels snapped
		to the nearest pixel boundaries. Pixels are mapped 1 to 1 with the parent
		object. If the bounds of the bitmap change, the bitmap is recreated
		instead of being stretched.

		If `cacheAsBitmapMatrix` is non-null and supported, the
		object is drawn to the off-screen bitmap using that matrix and the
		stretched and/or rotated results of that rendering are used to draw the
		object to the main display.

		No internal bitmap is created unless the `cacheAsBitmap`
		property is set to `true`.

		After you set the `cacheAsBitmap` property to
		`true`, the rendering does not change, however the display
		object performs pixel snapping automatically. The animation speed can be
		significantly faster depending on the complexity of the vector content.

		The `cacheAsBitmap` property is automatically set to
		`true` whenever you apply a filter to a display object (when
		its `filter` array is not empty), and if a display object has a
		filter applied to it, `cacheAsBitmap` is reported as
		`true` for that display object, even if you set the property to
		`false`. If you clear all filters for a display object, the
		`cacheAsBitmap` setting changes to what it was last set to.

		A display object does not use a bitmap even if the
		`cacheAsBitmap` property is set to `true` and
		instead renders from vector data in the following cases:

		* The bitmap is too large. In AIR 1.5 and Flash Player 10, the maximum
		size for a bitmap image is 8,191 pixels in width or height, and the total
		number of pixels cannot exceed 16,777,215 pixels.(So, if a bitmap image
		is 8,191 pixels wide, it can only be 2,048 pixels high.) In Flash Player 9
		and earlier, the limitation is is 2880 pixels in height and 2,880 pixels
		in width.
		*  The bitmap fails to allocate (out of memory error).

		The `cacheAsBitmap` property is best used with movie clips
		that have mostly static content and that do not scale and rotate
		frequently. With such movie clips, `cacheAsBitmap` can lead to
		performance increases when the movie clip is translated (when its _x_
		and _y_ position is changed).

		@see [Caching display objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/caching-display-objects.html)
	**/
	public var cacheAsBitmap(get, set):Bool;

	/**
		If non-null, this Matrix object defines how a display object is rendered when `cacheAsBitmap` is set to
		`true`. The application uses this matrix as a transformation matrix that is applied when rendering the
		bitmap version of the display object.

		_Adobe AIR profile support:_ This feature is supported on mobile devices, but it is not supported on desktop
		operating systems. It also has limited support on AIR for TV devices. Specifically, on AIR for TV devices,
		supported transformations include scaling and translation, but not rotation and skewing. See
		[AIR Profile Support](http://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
		for more information regarding API support across multiple profiles.

		With `cacheAsBitmapMatrix` set, the application retains a cached bitmap image across various 2D
		transformations, including translation, rotation, and scaling. If the application uses hardware acceleration,
		the object will be stored in video memory as a texture. This allows the GPU to apply the supported
		transformations to the object. The GPU can perform these transformations faster than the CPU.

		To use the hardware acceleration, set Rendering to GPU in the General tab of the iPhone Settings dialog box
		in Flash Professional CS5. Or set the `renderMode` property to gpu in the application descriptor file. Note
		that AIR for TV devices automatically use hardware acceleration if it is available.

		For example, the following code sends an untransformed bitmap representation of the display object to the GPU:

		```haxe
		var matrix:Matrix = new Matrix(); // creates an identity matrix
		mySprite.cacheAsBitmapMatrix = matrix;
		mySprite.cacheAsBitmap = true;
		```

		Usually, the identity matrix (`new Matrix()`) suffices. However, you can use another matrix, such as a
		scaled-down matrix, to upload a different bitmap to the GPU. For example, the following example applies a
		`cacheAsBitmapMatrix` matrix that is scaled by 0.5 on the x and y axes. The bitmap object that the GPU uses
		is smaller, however the GPU adjusts its size to match the `transform.matrix` property of the display object:

		```haxe
		var matrix:Matrix = new Matrix(); // creates an identity matrix
		matrix.scale(0.5, 0.5); // scales the matrix
		mySprite.cacheAsBitmapMatrix = matrix;
		mySprite.cacheAsBitmap = true;
		```

		Generally, you should choose to use a matrix that transforms the display object to the size that it will
		appear in the application. For example, if your application displays the bitmap version of the sprite scaled
		down by a half, use a matrix that scales down by a half. If you application will display the sprite larger
		than its current dimensions, use a matrix that scales up by that factor.

		**Note:** The `cacheAsBitmapMatrix` property is suitable for 2D transformations. If you need to apply
		transformations in 3D, you may do so by setting a 3D property of the object and manipulating its
		`transform.matrix3D` property. If the application is packaged using GPU mode, this allows the 3D transforms
		to be applied to the object by the GPU. The `cacheAsBitmapMatrix` is ignored for 3D objects.

		@see [Caching display objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/caching-display-objects.html)
	**/
	public var cacheAsBitmapMatrix(get, set):Matrix;

	/**
		An indexed array that contains each filter object currently associated
		with the display object. The openfl.filters package contains several
		classes that define specific filters you can use.

		Filters can be applied in Flash Professional at design time, or at run
		time by using Haxe code. To apply a filter by using Haxe,
		you must make a temporary copy of the entire `filters` array,
		modify the temporary array, then assign the value of the temporary array
		back to the `filters` array. You cannot directly add a new
		filter object to the `filters` array.

		To add a filter by using Haxe, perform the following steps
		(assume that the target display object is named
		`myDisplayObject`):

		 1. Create a new filter object by using the constructor method of your
		chosen filter class.
		 2. Assign the value of the `myDisplayObject.filters` array
		to a temporary array, such as one named `myFilters`.
		 3. Add the new filter object to the `myFilters` temporary
		array.
		 4. Assign the value of the temporary array to the
		`myDisplayObject.filters` array.

		If the `filters` array is undefined, you do not need to use
		a temporary array. Instead, you can directly assign an array literal that
		contains one or more filter objects that you create. The first example in
		the Examples section adds a drop shadow filter by using code that handles
		both defined and undefined `filters` arrays.

		To modify an existing filter object, you must use the technique of
		modifying a copy of the `filters` array:

		 1. Assign the value of the `filters` array to a temporary
		array, such as one named `myFilters`.
		 2. Modify the property by using the temporary array,
		`myFilters`. For example, to set the quality property of the
		first filter in the array, you could use the following code:
		`myFilters[0].quality = 1;`
		 3. Assign the value of the temporary array to the `filters`
		array.

		At load time, if a display object has an associated filter, it is
		marked to cache itself as a transparent bitmap. From this point forward,
		as long as the display object has a valid filter list, the player caches
		the display object as a bitmap. This source bitmap is used as a source
		image for the filter effects. Each display object usually has two bitmaps:
		one with the original unfiltered source display object and another for the
		final image after filtering. The final image is used when rendering. As
		long as the display object does not change, the final image does not need
		updating.

		The openfl.filters package includes classes for filters. For example, to
		create a DropShadow filter, you would write:

		@throws ArgumentError When `filters` includes a ShaderFilter
							  and the shader output type is not compatible with
							  this operation (the shader must specify a
							  `pixel4` output).
		@throws ArgumentError When `filters` includes a ShaderFilter
							  and the shader doesn't specify any image input or
							  the first input is not an `image4` input.
		@throws ArgumentError When `filters` includes a ShaderFilter
							  and the shader specifies an image input that isn't
							  provided.
		@throws ArgumentError When `filters` includes a ShaderFilter, a
							  ByteArray or Vector<Float> instance as a shader
							  input, and the `width` and
							  `height` properties aren't specified for
							  the ShaderInput object, or the specified values
							  don't match the amount of data in the input data.
							  See the `ShaderInput.input` property for
							  more information.
	**/
	public var filters(get, set):Array<BitmapFilter>;

	/**
		Indicates the height of the display object, in pixels. The height is
		calculated based on the bounds of the content of the display object. When
		you set the `height` property, the `scaleY` property
		is adjusted accordingly, as shown in the following code:

		Except for TextField and Video objects, a display object with no
		content (such as an empty sprite) has a height of 0, even if you try to
		set `height` to a different value.

		Only `scaleY` changes, as if the display object weren't turned or
		skewed, and a negative value mirrors it. With the `openfl_flash_strict`
		define, it is like in Flash Player and AIR: both scales of a turned or
		skewed display object change, and its height afterwards may not be the
		value that was set. A mirrored one is no longer mirrored, and a negative
		value is ignored.

		@see [Manipulating size and scaling objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/manipulating-size-and-scaling-objects.html)
	**/
	@:keep public var height(get, set):Float;

	/**
		Returns a LoaderInfo object containing information about loading the file
		to which this display object belongs. The `loaderInfo` property
		is defined only for the root display object of a SWF file or for a loaded
		Bitmap (not for a Bitmap that is drawn with Haxe). To find the
		`loaderInfo` object associated with the SWF file that contains
		a display object named `myDisplayObject`, use
		`myDisplayObject.root.loaderInfo`.

		A large SWF file can monitor its download by calling
		`this.root.loaderInfo.addEventListener(Event.COMPLETE,
		func)`.
	**/
	public var loaderInfo(get, never):LoaderInfo;

	/**
		The calling display object is masked by the specified `mask`
		object. To ensure that masking works when the Stage is scaled, the
		`mask` display object must be in an active part of the display
		list. The `mask` object itself is not drawn. Set
		`mask` to `null` to remove the mask.

		To be able to scale a mask object, it must be on the display list. To
		be able to drag a mask Sprite object (by calling its
		`startDrag()` method), it must be on the display list. To call
		the `startDrag()` method for a mask sprite based on a
		`mouseDown` event being dispatched by the sprite, set the
		sprite's `buttonMode` property to `true`.

		When display objects are cached by setting the
		`cacheAsBitmap` property to `true` an the
		`cacheAsBitmapMatrix` property to a Matrix object, both the
		mask and the display object being masked must be part of the same cached
		bitmap. Thus, if the display object is cached, then the mask must be a
		child of the display object. If an ancestor of the display object on the
		display list is cached, then the mask must be a child of that ancestor or
		one of its descendents. If more than one ancestor of the masked object is
		cached, then the mask must be a descendent of the cached container closest
		to the masked object in the display list.

		**Note:** A single `mask` object cannot be used to mask
		more than one calling display object. When the `mask` is
		assigned to a second display object, it is removed as the mask of the
		first object, and that object's `mask` property becomes
		`null`.

		@see [Masking display objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/masking-display-objects.html)
	**/
	public var mask(get, set):DisplayObject;

	/**
		Obtains the meta data object of the DisplayObject instance if meta data
		was stored alongside the the instance of this DisplayObject in the SWF
		file through a PlaceObject4 tag.
	**/
	public var metaData(get, set):Dynamic;

	// normal masks cannot be shared by multiple display objects, but swfs may
	// define clipping layers, which involve depth checks where multiple display
	// objects are allowed to be masked.
	@:noCompletion private var clippingLayer(get, set):DisplayObject;

	@:noCompletion private var __hasClippingLayer:Bool = false;

	/**
		Indicates the x coordinate of the mouse or user input device position, in
		pixels.

		**Note**: For a DisplayObject that has been rotated, the returned x
		coordinate will reflect the non-rotated object.

		@see [Capturing mouse input](https://books.openfl.org/openfl-developers-guide/mouse-input/capturing-mouse-input.html)
	**/
	public var mouseX(get, never):Float;

	/**
		Indicates the y coordinate of the mouse or user input device position, in
		pixels.

		**Note**: For a DisplayObject that has been rotated, the returned y
		coordinate will reflect the non-rotated object.

		@see [Capturing mouse input](https://books.openfl.org/openfl-developers-guide/mouse-input/capturing-mouse-input.html)
	**/
	public var mouseY(get, never):Float;

	/**
		Indicates the instance name of the DisplayObject. The object can be
		identified in the child list of its parent display object container by
		calling the `getChildByName()` method of the display object
		container.

		@throws IllegalOperationError If you are attempting to set this property
									  on an object that was placed on the timeline
									  in the Flash authoring tool.
	**/
	public var name(get, set):String;

	/**
		Specifies whether the display object is opaque with a certain background
		color. A transparent bitmap contains alpha channel data and is drawn
		transparently. An opaque bitmap has no alpha channel (and renders faster
		than a transparent bitmap). If the bitmap is opaque, you specify its own
		background color to use.

		If set to a number value, the surface is opaque (not transparent) with
		the RGB background color that the number specifies. If set to
		`null`(the default value), the display object has a
		transparent background.

		The `opaqueBackground` property is intended mainly for use
		with the `cacheAsBitmap` property, for rendering optimization.
		For display objects in which the `cacheAsBitmap` property is
		set to true, setting `opaqueBackground` can improve rendering
		performance.

		The opaque background region is _not_ matched when calling the
		`hitTestPoint()` method with the `shapeFlag`
		parameter set to `true`.

		The opaque background region does not respond to mouse events.

		@see [Setting an opaque background](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/setting-an-opaque-background.html)
	**/
	public var opaqueBackground(get, set):Null<Int>;

	/**
		Indicates the DisplayObjectContainer object that contains this display
		object. Use the `parent` property to specify a relative path to
		display objects that are above the current display object in the display
		list hierarchy.

		You can use `parent` to move up multiple levels in the
		display list as in the following:

		```haxe
		this.parent.parent.alpha = 20;
		```

		@throws SecurityError The parent display object belongs to a security
							  sandbox to which you do not have access. You can
							  avoid this situation by having the parent movie call
							  the `Security.allowDomain()` method.

		@see [Traversing the display list](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/traversing-the-display-list.html)
	**/
	public var parent(default, null):DisplayObjectContainer;

	@:noCompletion private var __root:DisplayObject;

	/**
		For a display object in a loaded SWF file, the `root` property
		is the top-most display object in the portion of the display list's tree
		structure represented by that SWF file. For a Bitmap object representing a
		loaded image file, the `root` property is the Bitmap object
		itself. For the instance of the main class of the first SWF file loaded,
		the `root` property is the display object itself. The
		`root` property of the Stage object is the Stage object itself.
		The `root` property is set to `null` for any display
		object that has not been added to the display list, unless it has been
		added to a display object container that is off the display list but that
		is a child of the top-most display object in a loaded SWF file.

		For example, if you create a new Sprite object by calling the
		`Sprite()` constructor method, its `root` property
		is `null` until you add it to the display list (or to a display
		object container that is off the display list but that is a child of the
		top-most display object in a SWF file).

		For a loaded SWF file, even though the Loader object used to load the
		file may not be on the display list, the top-most display object in the
		SWF file has its `root` property set to itself. The Loader
		object does not have its `root` property set until it is added
		as a child of a display object for which the `root` property is
		set.

		@see [Traversing the display list](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/traversing-the-display-list.html)
	**/
	public var root(get, never):DisplayObject;

	/**
		Indicates the rotation of the DisplayObject instance, in degrees, from its
		original orientation. Values from 0 to 180 represent clockwise rotation;
		values from 0 to -180 represent counterclockwise rotation. Values outside
		this range are added to or subtracted from 360 to obtain a value within
		the range. For example, the statement `my_video.rotation = 450`
		is the same as ` my_video.rotation = 90`. A 3D display object's rotation is its
		`rotationZ`, which reads as it was set.

		@see [Rotating objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/rotating-objects.html)
	**/
	@:keep public var rotation(get, set):Float;

	/**
		Indicates the x-axis rotation of the DisplayObject instance, in degrees, from its original orientation
		relative to the 3D parent container. Values from 0 to 180 represent clockwise rotation; values from 0 to
		-180 represent counterclockwise rotation. A value outside this range turns the object as the value a full
		turn away does, and is read back as it was set. After a change made to the object's `transform.matrix3D`,
		the angle is read from the matrix, within the range.

		Setting it, to any value, makes the display object 3D.
	**/
	@:keep public var rotationX(get, set):Float;

	/**
		Indicates the y-axis rotation of the DisplayObject instance, in degrees, from its original orientation
		relative to the 3D parent container. Values from 0 to 180 represent clockwise rotation; values from 0 to
		-180 represent counterclockwise rotation. A value outside this range turns the object as the value a full
		turn away does, and is read back as it was set. After a change made to the object's `transform.matrix3D`,
		the angle is read from the matrix, within the range.

		Setting it, to any value, makes the display object 3D.
	**/
	@:keep public var rotationY(get, set):Float;

	/**
		Indicates the z-axis rotation of the DisplayObject instance, in degrees, from its original orientation
		relative to the 3D parent container. Values from 0 to 180 represent clockwise rotation; values from 0 to
		-180 represent counterclockwise rotation. A value outside this range turns the object as the value a full
		turn away does, and is read back as it was set. After a change made to the object's `transform.matrix3D`,
		the angle is read from the matrix, within the range.

		Setting it, to any value, makes the display object 3D.

		On a 2D display object it is 0, whatever `rotation` is; on a 3D one, `rotation` is this angle.
	**/
	@:keep public var rotationZ(get, set):Float;

	/**
		The current scaling grid that is in effect. If set to `null`,
		the entire display object is scaled normally when any scale transformation
		is applied.

		When you define the `scale9Grid` property, the display
		object is divided into a grid with nine regions based on the
		`scale9Grid` rectangle, which defines the center region of the
		grid. The eight other regions of the grid are the following areas:

		* The upper-left corner outside of the rectangle
		* The area above the rectangle
		* The upper-right corner outside of the rectangle
		* The area to the left of the rectangle
		* The area to the right of the rectangle
		* The lower-left corner outside of the rectangle
		* The area below the rectangle
		* The lower-right corner outside of the rectangle

		You can think of the eight regions outside of the center (defined by
		the rectangle) as being like a picture frame that has special rules
		applied to it when scaled.

		**Note:** Content that is not rendered through the `graphics` interface
		of a display object will not be affected by the `scale9Grid` property.

		When the `scale9Grid` property is set and a display object
		is scaled, all text and gradients are scaled normally; however, for other
		types of objects the following rules apply:

		* Content in the center region is scaled normally.
		* Content in the corners is not scaled.
		* Content in the top and bottom regions is scaled horizontally only.
		* Content in the left and right regions is scaled vertically only.
		* All fills (including bitmaps, video, and gradients) are stretched to
		fit their shapes.

		If a display object is rotated, all subsequent scaling is normal (and
		the `scale9Grid` property is ignored).

		For example, consider the following display object and a rectangle that
		is applied as the display object's `scale9Grid`:

		| | |
		| --- | --- |
		| ![display object image](/images/scale9Grid-a.jpg)<br>The display object. | ![display object scale 9 region](/images/scale9Grid-b.jpg)<br>The red rectangle shows the scale9Grid. |

		When the display object is scaled or stretched, the objects within the rectangle scale normally, but the
		objects outside of the rectangle scale according to the `scale9Grid` rules:

		| | |
		| --- | --- |
		| Scaled to 75%: | ![display object at 75%](/images/scale9Grid-c.jpg) |
		| Scaled to 50%: | ![display object at 50%](/images/scale9Grid-d.jpg) |
		| Scaled to 25%: | ![display object at 25%](/images/scale9Grid-e.jpg) |
		| Stretched horizontally 150%: | ![display stretched 150%](/images/scale9Grid-f.jpg) |

		A common use for setting `scale9Grid` is to set up a display
		object to be used as a component, in which edge regions retain the same
		width when the component is scaled.

		@throws ArgumentError If you pass an invalid argument to the method.
	**/
	public var scale9Grid(get, set):Rectangle;

	/**
		Indicates the horizontal scale (percentage) of the object as applied from
		the registration point. The default registration point is (0,0). 1.0
		equals 100% scale.

		Scaling the local coordinate system changes the `x` and
		`y` property values, which are defined in whole pixels.

		@see [Manipulating size and scaling objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/manipulating-size-and-scaling-objects.html)
	**/
	@:keep public var scaleX(get, set):Float;

	/**
		Indicates the vertical scale (percentage) of an object as applied from the
		registration point of the object. The default registration point is (0,0).
		1.0 is 100% scale.

		Scaling the local coordinate system changes the `x` and
		`y` property values, which are defined in whole pixels.

		@see [Manipulating size and scaling objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/manipulating-size-and-scaling-objects.html)
	**/
	@:keep public var scaleY(get, set):Float;

	/**
		Indicates the depth scale (percentage) of an object as applied from the registration point of the object.
		The default registration point is (0,0). 1.0 is 100% scale.

		Scaling the local coordinate system changes the `x`, `y` and `z` property values, which are defined in whole
		pixels.
	**/
	@:keep public var scaleZ(get, set):Float;

	/**
		The scroll rectangle bounds of the display object. The display object is
		cropped to the size defined by the rectangle, and it scrolls within the
		rectangle when you change the `x` and `y` properties
		of the `scrollRect` object.

		The properties of the `scrollRect` Rectangle object use the
		display object's coordinate space and are scaled just like the overall
		display object. The corner bounds of the cropped window on the scrolling
		display object are the origin of the display object (0,0) and the point
		defined by the width and height of the rectangle. They are not centered
		around the origin, but use the origin to define the upper-left corner of
		the area. A scrolled display object always scrolls in whole pixel
		increments.

		You can scroll an object left and right by setting the `x`
		property of the `scrollRect` Rectangle object. You can scroll
		an object up and down by setting the `y` property of the
		`scrollRect` Rectangle object. If the display object is rotated
		90° and you scroll it left and right, the display object actually scrolls
		up and down.

		@see [Panning and scrolling display objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/panning-and-scrolling-display-objects.html)
	**/
	public var scrollRect(get, set):Rectangle;

	/**
		**BETA**

		Applies a custom Shader object to use when rendering this display object (or its children) when using
		hardware rendering. This occurs as a single-pass render on this object only, if visible. In order to
		apply a post-process effect to multiple display objects at once, enable `cacheAsBitmap` or use the
		`filters` property with a ShaderFilter
	**/
	@:beta public var shader(get, set):Shader;

	/**
		The Stage of the display object. A Flash runtime application has only one
		Stage object. For example, you can create and load multiple display
		objects into the display list, and the `stage` property of each
		display object refers to the same Stage object (even if the display object
		belongs to a loaded SWF file).

		If a display object is not added to the display list, its
		`stage` property is set to `null`.

		@see [Traversing the display list](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/traversing-the-display-list.html)
	**/
	public var stage(default, null):Stage;

	/**
		An object with properties pertaining to a display object's matrix, color
		transform, and pixel bounds. The specific properties — matrix,
		colorTransform, and three read-only properties
		(`concatenatedMatrix`, `concatenatedColorTransform`,
		and `pixelBounds`) — are described in the entry for the
		Transform class.

		Each of the transform object's properties is itself an object. This
		concept is important because the only way to set new values for the matrix
		or colorTransform objects is to create a new object and copy that object
		into the transform.matrix or transform.colorTransform property.

		For example, to increase the `tx` value of a display
		object's matrix, you must make a copy of the entire matrix object, then
		copy the new object into the matrix property of the transform object:
		` var myMatrix:Matrix =
		myDisplayObject.transform.matrix; myMatrix.tx += 10;
		myDisplayObject.transform.matrix = myMatrix; `

		You cannot directly set the `tx` property. The following
		code has no effect on `myDisplayObject`:
		` myDisplayObject.transform.matrix.tx +=
		10; `

		You can also copy an entire transform object and assign it to another
		display object's transform property. For example, the following code
		copies the entire transform object from `myOldDisplayObj` to
		`myNewDisplayObj`:
		`myNewDisplayObj.transform = myOldDisplayObj.transform;`

		The resulting display object, `myNewDisplayObj`, now has the
		same values for its matrix, color transform, and pixel bounds as the old
		display object, `myOldDisplayObj`.

		Note that AIR for TV devices use hardware acceleration, if it is
		available, for color transforms.
	**/
	@:keep public var transform(get, set):Transform;

	/**
		Whether or not the display object is visible. Display objects that are not
		visible are disabled. For example, if `visible=false` for an
		InteractiveObject instance, it cannot be clicked.
	**/
	public var visible(get, set):Bool;

	/**
		Indicates the width of the display object, in pixels. The width is
		calculated based on the bounds of the content of the display object. When
		you set the `width` property, the `scaleX` property
		is adjusted accordingly, as shown in the following code:

		Except for TextField and Video objects, a display object with no
		content (such as an empty sprite) has a width of 0, even if you try to set
		`width` to a different value.

		Only `scaleX` changes, as if the display object weren't turned or
		skewed, and a negative value mirrors it. With the `openfl_flash_strict`
		define, it is like in Flash Player and AIR: both scales of a turned or
		skewed display object change, and its width afterwards may not be the
		value that was set. A mirrored one is no longer mirrored, and a negative
		value is ignored.

		@see [Manipulating size and scaling objects](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/manipulating-size-and-scaling-objects.html)
	**/
	@:keep public var width(get, set):Float;

	/**
		Indicates the _x_ coordinate of the DisplayObject instance relative
		to the local coordinates of the parent DisplayObjectContainer. If the
		object is inside a DisplayObjectContainer that has transformations, it is
		in the local coordinate system of the enclosing DisplayObjectContainer.
		Thus, for a DisplayObjectContainer rotated 90° counterclockwise, the
		DisplayObjectContainer's children inherit a coordinate system that is
		rotated 90° counterclockwise. The object's coordinates refer to the
		registration point position.

		@see [Changing position](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/changing-position.html)
	**/
	@:keep public var x(get, set):Float;

	/**
		Indicates the _y_ coordinate of the DisplayObject instance relative
		to the local coordinates of the parent DisplayObjectContainer. If the
		object is inside a DisplayObjectContainer that has transformations, it is
		in the local coordinate system of the enclosing DisplayObjectContainer.
		Thus, for a DisplayObjectContainer rotated 90° counterclockwise, the
		DisplayObjectContainer's children inherit a coordinate system that is
		rotated 90° counterclockwise. The object's coordinates refer to the
		registration point position.

		@see [Changing position](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/changing-position.html)
	**/
	@:keep public var y(get, set):Float;

	/**
		Indicates the z coordinate position along the z-axis of the DisplayObject instance relative to
		the 3D parent container. The z property is used for 3D coordinates, not screen or pixel
		coordinates. Positive values move the object away from the viewer.

		Setting `z`, `rotationX`, `rotationY`, `rotationZ` or `scaleZ`, even to its current value,
		gives the display object a 3D transform, held in a Matrix3D object: `transform.matrix3D`
		returns it and `transform.matrix` returns `null`. The x and y properties are then positions
		relative to the 3D parent container. Setting `transform.matrix` gives the display object back
		a 2D transform.
	**/
	@:keep public var z(get, set):Float;

	@:noCompletion private var __accessibilityProperties:AccessibilityProperties;
	@:noCompletion private var __alpha:Float;
	@:noCompletion private var __blendMode:BlendMode;
	@:noCompletion private var __blendRenderer:Context3DBlendShader;
	@:noCompletion private var __blendShader:Shader;
	@:noCompletion private var __cacheAsBitmap:Bool;
	@:noCompletion private var __cacheAsBitmapMatrix:Matrix;
	@:noCompletion private var __cacheBitmap:Bitmap;
	@:noCompletion private var __cacheBitmapBackground:Null<Int>;
	@:noCompletion private var __cacheBitmapColorTransform:ColorTransform;
	@:noCompletion private var __cacheBitmapData:BitmapData;
	@:noCompletion private var __cacheBitmapData2:BitmapData;
	@:noCompletion private var __cacheBitmapData3:BitmapData;
	@:noCompletion private var __cacheBitmapMask:CacheBitmapMask;
	@:noCompletion private var __cacheBitmapMatrix:Matrix;
	// The pixel ratio the cache bitmap was made for
	@:noCompletion private var __cacheBitmapPixelRatio:Float;
	// The __renderTransform the cache bitmap was placed with
	@:noCompletion private var __cacheBitmapPlace:Matrix;
	@:noCompletion private var __cacheBitmapScale3D:Matrix;
	@:noCompletion private var __cacheBitmapRenderer:DisplayObjectRenderer;
	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion private var __cairo:#if lime Cairo #else Dynamic #end;
	@:noCompletion private var __children:Array<DisplayObject>;
	@:noCompletion private var __customRenderClear:Bool;
	@:noCompletion private var __customRenderEvent:RenderEvent;
	@:noCompletion private var __drawsNothing:Bool;
	@:noCompletion private var __drawableType:IBitmapDrawableType;
	@:noCompletion private var __filters:Array<BitmapFilter>;
	@:noCompletion private var __graphics:Graphics;
	@:noCompletion private var __interactive:Bool;
	@:noCompletion private var __isCacheBitmapForDraw:Bool;
	@:noCompletion private var __isCacheBitmapRender:Bool;
	@:noCompletion private var __isMask:Bool;
	@:noCompletion private var __loaderInfo:LoaderInfo;
	@:noCompletion private var __mask:DisplayObject;
	@:noCompletion private var __maskTarget:DisplayObject;
	@:noCompletion private var __metaData:Dynamic;
	@:noCompletion private var __name:String;
	@:noCompletion private var __opaqueBackground:Null<Int>;
	@:noCompletion private var __objectTransform:Transform;
	@:noCompletion private var __perspectiveProjection:PerspectiveProjection;
	@:noCompletion private var __renderable:Bool;
	@:noCompletion private var __renderDirty:Bool;
	@:noCompletion private var __renderParent:DisplayObject;
	// Set while the object is drawn in 3D, as it or an ancestor has a 3D transform: the object whose
	// perspective projection draws it, the object whose space that projection works in (null for the
	// Stage's), and the object's transform up to that space
	@:noCompletion private var __renderProjection:DisplayObject;
	@:noCompletion private var __renderProjectionBase:DisplayObject;
	@:noCompletion private var __renderTransform:Matrix;
	@:noCompletion private var __renderTransform3D:Matrix3D;
	@:noCompletion private var __renderTransformCache:Matrix;
	@:noCompletion private var __renderTransformChanged:Bool;
	@:noCompletion private var __rotation:Float;
	@:noCompletion private var __rotationCosine:Float;
	@:noCompletion private var __rotationX:Float;
	@:noCompletion private var __rotationY:Float;
	// The angle set on a 3D object, 0 on a 2D one; __rotation is the same turn between -180 and 180
	@:noCompletion private var __rotationZ:Float;
	@:noCompletion private var __rotationSine:Float;
	@:noCompletion private var __scale9Grid:Rectangle;
	@:noCompletion private var __scaleX:Float;
	@:noCompletion private var __scaleY:Float;
	@:noCompletion private var __scaleZ:Float;
	// The angle in radians from where the rotation puts the y axis to where a skewed matrix has it, 0 without a skew
	@:noCompletion private var __skew:Float;
	@:noCompletion private var __scrollRect:Rectangle;
	@:noCompletion private var __shader:Shader;
	@:noCompletion private var __softwareBlendMode:SoftwareBlendMode;
	@:noCompletion private var __tempPoint:Point;
	@:noCompletion private var __transform:Matrix;
	// null while the object is 2D; when 3D, __transform holds its x-y part, which 2D code uses
	@:noCompletion private var __transform3D:Matrix3D;
	// __transform3D's values when last read, to notice changes made through its own methods
	@:noCompletion private var __transform3DData:Vector<Float>;
	// Once the program holds __transform3D: the values that the object was given or set itself, and those that
	// the program last left in the matrix. Both are for when it gives the matrix to another object.
	@:noCompletion private var __transform3DOwn:Vector<Float>;
	@:noCompletion private var __transform3DGiven:Vector<Float>;
	// __transform3D's rawData when __transform3DGiven was taken: identity() and others put a new one in its place
	@:noCompletion private var __transform3DRawData:Vector<Float>;
	@:noCompletion private var __transformDirty:Bool;
	@:noCompletion private var __visible:Bool;
	@:noCompletion private var __worldAlpha:Float;
	@:noCompletion private var __worldAlphaChanged:Bool;
	@:noCompletion private var __worldBlendMode:BlendMode;
	@:noCompletion private var __worldClip:Rectangle;
	@:noCompletion private var __worldClipChanged:Bool;
	@:noCompletion private var __worldColorTransform:ColorTransform;
	@:noCompletion private var __worldShader:Shader;
	@:noCompletion private var __worldScale9Grid:Rectangle;
	@:noCompletion private var __worldTransform:Matrix;
	@:noCompletion private var __worldVisible:Bool;
	@:noCompletion private var __worldVisibleChanged:Bool;
	@:noCompletion private var __worldTransformInvalid:Bool;
	@:noCompletion private var __worldZ:Int;
	#if (js && html5)
	@:noCompletion private var __canvas:CanvasElement;
	@:noCompletion private var __context:CanvasRenderingContext2D;
	@:noCompletion private var __style:CSSStyleDeclaration;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(DisplayObject.prototype, {
			"accessibilityProperties": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_accessibilityProperties (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_accessibilityProperties (v); }")
			},
			"alpha": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_alpha (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_alpha (v); }")
			},
			"blendMode": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_blendMode (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_blendMode (v); }")
			},
			"blendShader": {
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_blendShader (v); }")
			},
			"cacheAsBitmap": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_cacheAsBitmap (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_cacheAsBitmap (v); }")
			},
			"cacheAsBitmapMatrix": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_cacheAsBitmapMatrix (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_cacheAsBitmapMatrix (v); }")
			},
			"filters": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_filters (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_filters (v); }")
			},
			"height": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_height (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_height (v); }")
			},
			"loaderInfo": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_loaderInfo (); }")
			},
			"mask": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_mask (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_mask (v); }")
			},
			"metaData": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_metaData (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_metaData (v); }")
			},
			"mouseX": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_mouseX (); }")
			},
			"mouseY": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_mouseY (); }")
			},
			"name": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_name (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_name (v); }")
			},
			"opaqueBackground": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_opaqueBackground (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_opaqueBackground (v); }")
			},
			"root": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_root (); }")
			},
			"rotation": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_rotation (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_rotation (v); }")
			},
			"rotationX": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_rotationX (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_rotationX (v); }")
			},
			"rotationY": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_rotationY (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_rotationY (v); }")
			},
			"rotationZ": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_rotationZ (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_rotationZ (v); }")
			},
			"scale9Grid": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_scale9Grid (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_scale9Grid (v); }")
			},
			"scaleX": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_scaleX (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_scaleX (v); }")
			},
			"scaleY": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_scaleY (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_scaleY (v); }")
			},
			"scaleZ": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_scaleZ (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_scaleZ (v); }")
			},
			"scrollRect": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_scrollRect (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_scrollRect (v); }")
			},
			"shader": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_shader (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_shader (v); }")
			},
			"transform": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_transform (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_transform (v); }")
			},
			"visible": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_visible (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_visible (v); }")
			},
			"width": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_width (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_width (v); }")
			},
			"x": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_x (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_x (v); }")
			},
			"y": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_y (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_y (v); }")
			},
			"z": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_z (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_z (v); }")
			},
		});
	}
	#end

	@:noCompletion private function new()
	{
		super();

		__drawableType = DISPLAY_OBJECT;

		__alpha = 1;
		__blendMode = NORMAL;
		__cacheAsBitmap = false;
		__transform = new Matrix();
		__visible = true;

		__rotation = 0;
		__rotationSine = 0;
		__rotationCosine = 1;
		__rotationX = 0;
		__rotationY = 0;
		__rotationZ = 0;
		__scaleX = 1;
		__scaleY = 1;
		__scaleZ = 1;
		__skew = 0;

		__worldAlpha = 1;
		__worldBlendMode = NORMAL;
		__worldTransform = new Matrix();
		__worldColorTransform = new ColorTransform();
		__renderTransform = new Matrix();
		__worldVisible = true;

		name = "instance" + (++__instanceCount);

		if (__initStage != null)
		{
			this.stage = __initStage;
			__root = this;
			__initStage = null;
			this.stage.__addChild(this);
		}
	}

	@SuppressWarnings("checkstyle:Dynamic")
	public override function addEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		switch (type)
		{
			case Event.ACTIVATE, Event.DEACTIVATE, Event.ENTER_FRAME, Event.EXIT_FRAME, Event.FRAME_CONSTRUCTED, Event.RENDER:
				if (!__broadcastEvents.exists(type))
				{
					__broadcastEvents.set(type, []);
				}

				var dispatchers = __broadcastEvents.get(type);

				if (dispatchers.indexOf(this) == -1)
				{
					dispatchers.push(this);
				}

			case RenderEvent.CLEAR_DOM, RenderEvent.RENDER_CAIRO, RenderEvent.RENDER_CANVAS, RenderEvent.RENDER_DOM, RenderEvent.RENDER_OPENGL:
				if (__customRenderEvent == null)
				{
					__customRenderEvent = new RenderEvent(null);
					__customRenderEvent.objectColorTransform = new ColorTransform();
					__customRenderEvent.objectMatrix = new Matrix();
					__customRenderClear = true;
					__setRenderDirty();
				}

			#if (!flash_doc_gen || air_doc_gen)
			case NativeDragEvent.NATIVE_DRAG_ENTER, NativeDragEvent.NATIVE_DRAG_OVER, NativeDragEvent.NATIVE_DRAG_EXIT, NativeDragEvent.NATIVE_DRAG_DROP,
				NativeDragEvent.NATIVE_DRAG_UPDATE:
				@:privateAccess NativeDragManager.__listen();
			#end

			default:
		}

		super.addEventListener(type, listener, useCapture, priority, useWeakReference);
	}

	public override function willTrigger(type:String):Bool
	{
		var object:DisplayObject = this;

		while (object != null)
		{
			if (object.hasEventListener(type)) return true;
			object = object.parent;
		}

		return false;
	}

	public override function dispatchEvent(event:Event):Bool
	{
		if (event.__dispatching)
		{
			// if the event is already dispatching, it may still need to be
			// passed to more of the original listeners. to redispatch without
			// affecting the state of the event object that is passed those
			// remaining original listeners, we need to create a clone that has
			// its own distinct state.
			event = event.__cloneToRedispatch();
		}
		else
		{
			event.__startAnew();
		}
		event.__dispatching = true;

		if ((event is MouseEvent))
		{
			var mouseEvent:MouseEvent = cast event;
			mouseEvent.stageX = __getRenderTransform().__transformX(mouseEvent.localX, mouseEvent.localY);
			mouseEvent.stageY = __getRenderTransform().__transformY(mouseEvent.localX, mouseEvent.localY);
		}
		else if ((event is TouchEvent))
		{
			var touchEvent:TouchEvent = cast event;
			touchEvent.stageX = __getRenderTransform().__transformX(touchEvent.localX, touchEvent.localY);
			touchEvent.stageY = __getRenderTransform().__transformY(touchEvent.localX, touchEvent.localY);
		}

		event.target = this;

		var result = __dispatchWithCapture(event);
		event.__dispatching = false;
		event.__wasDispatched = true;
		return result;
	}

	/**
		Returns a rectangle that defines the area of the display object relative
		to the coordinate system of the `targetCoordinateSpace` object.
		Consider the following code, which shows how the rectangle returned can
		vary depending on the `targetCoordinateSpace` parameter that
		you pass to the method:

		**Note:** Use the `localToGlobal()` and
		`globalToLocal()` methods to convert the display object's local
		coordinates to display coordinates, or display coordinates to local
		coordinates, respectively.

		The `getBounds()` method is similar to the
		`getRect()` method; however, the Rectangle returned by the
		`getBounds()` method includes any strokes on shapes, whereas
		the Rectangle returned by the `getRect()` method does not. For
		an example, see the description of the `getRect()` method.

		@param targetCoordinateSpace The display object that defines the
									 coordinate system to use.
		@return The rectangle that defines the area of the display object relative
				to the `targetCoordinateSpace` object's coordinate
				system.
	**/
	public function getBounds(targetCoordinateSpace:DisplayObject):Rectangle
	{
		var matrix = Matrix.__pool.get();

		if (targetCoordinateSpace != null && targetCoordinateSpace != this)
		{
			matrix.copyFrom(__getWorldTransform());

			var targetMatrix = Matrix.__pool.get();

			targetMatrix.copyFrom(targetCoordinateSpace.__getWorldTransform());
			targetMatrix.invert();

			matrix.concat(targetMatrix);

			Matrix.__pool.release(targetMatrix);
		}
		else
		{
			matrix.identity();
		}

		var bounds = new Rectangle();
		// Objects drawn in 3D measure where they are drawn, in this space
		__boundsObject = this;
		__boundsTarget = targetCoordinateSpace != null ? targetCoordinateSpace : this;
		__getBounds(bounds, matrix);
		__boundsObject = null;
		__boundsTarget = null;

		Matrix.__pool.release(matrix);

		return bounds;
	}

	/**
		Returns a rectangle that defines the boundary of the display object, based
		on the coordinate system defined by the `targetCoordinateSpace`
		parameter, excluding any strokes on shapes. The values that the
		`getRect()` method returns are the same or smaller than those
		returned by the `getBounds()` method.

		**Note:** Use `localToGlobal()` and
		`globalToLocal()` methods to convert the display object's local
		coordinates to Stage coordinates, or Stage coordinates to local
		coordinates, respectively.

		@param targetCoordinateSpace The display object that defines the
									 coordinate system to use.
		@return The rectangle that defines the area of the display object relative
				to the `targetCoordinateSpace` object's coordinate
				system.
	**/
	public function getRect(targetCoordinateSpace:DisplayObject):Rectangle
	{
		// getBounds() may be a program's own, which can throw, or ask for the rect of something else
		var withoutLines = Graphics.__withoutLines;
		Graphics.__withoutLines = true;

		try
		{
			var rect = getBounds(targetCoordinateSpace);
			Graphics.__withoutLines = withoutLines;
			return rect;
		}
		catch (e:Dynamic)
		{
			Graphics.__withoutLines = withoutLines;
			#if cpp
			cpp.Lib.rethrow(e);
			#elseif neko
			neko.Lib.rethrow(e);
			#elseif js
			js.Lib.rethrow();
			#else
			throw e;
			#end
			return null;
		}
	}

	/**
		Converts the `point` object from the Stage (global) coordinates
		to the display object's (local) coordinates.

		To use this method, first create an instance of the Point class. The
		_x_ and _y_ values that you assign represent global coordinates
		because they relate to the origin (0,0) of the main display area. Then
		pass the Point instance as the parameter to the
		`globalToLocal()` method. The method returns a new Point object
		with _x_ and _y_ values that relate to the origin of the display
		object instead of the origin of the Stage.

		@param point An object created with the Point class. The Point object
					 specifies the _x_ and _y_ coordinates as
					 properties.
		@return A Point object with coordinates relative to the display object.
	**/
	public function globalToLocal(pos:Point):Point
	{
		if (pos == null)
		{
			throw new TypeError("Error #2007: Parameter point must be non-null.", 2007);
		}

		return __globalToLocal(pos, new Point());
	}

	/**
		Converts a two-dimensional point from the Stage (global) coordinates to a three-dimensional
		display object's (local) coordinates.

		The result is where the line of sight through the point, from the viewpoint of the perspective
		projection that draws this display object, meets the display object's own plane (its local z of
		0). The projection is the one `local3DToGlobal()` uses.

		@param point A two dimensional Point object representing global x and y coordinates.
		@return A Vector3D object with coordinates relative to the three-dimensional display object.
	**/
	public function globalToLocal3D(point:Point):Vector3D
	{
		if (point == null)
		{
			throw new TypeError("Error #2007: Parameter point must be non-null.", 2007);
		}

		var container = __getProjectionContainer();

		if (container == null)
		{
			return new Vector3D();
		}

		var base = __getProjectionBase(container);
		var center = new Point();
		var focalLength = __getProjectionValues(container, center);

		var x = point.x;
		var y = point.y;

		if (base != null)
		{
			var renderTransform = base.__getRenderTransform();
			x = renderTransform.__transformInverseX(point.x, point.y);
			y = renderTransform.__transformInverseY(point.x, point.y);
		}

		var matrix = __getPlaneInverse(__getTransform3DTo(base, true));

		if (matrix == null)
		{
			return new Vector3D();
		}

		// The line of sight runs from the eye, focalLength in front of the projection center, through the
		// point on the screen; both ends are taken into local space, where the plane is z = 0
		var eye = matrix.transformVector(__getEye(center.x, center.y, focalLength, x, y));
		var screen = matrix.transformVector(new Vector3D(x, y, 0));
		var deltaZ = screen.z - eye.z;

		if (deltaZ == 0)
		{
			return new Vector3D(screen.x, screen.y, 0);
		}

		var t = -eye.z / deltaZ;
		return new Vector3D(eye.x + (screen.x - eye.x) * t, eye.y + (screen.y - eye.y) * t, 0);
	}

	/**
		Evaluates the bounding box of the display object to see if it overlaps or
		intersects with the bounding box of the `obj` display object.

		@param obj The display object to test against.
		@return `true` if the bounding boxes of the display objects
				intersect; `false` if not.
	**/
	public function hitTestObject(obj:DisplayObject):Bool
	{
		if (obj == null) return false;

		// Both boxes are the ones on the stage, and touch with their edges already
		var bounds = Rectangle.__pool.get();
		var otherBounds = Rectangle.__pool.get();
		__getStageBounds(bounds);
		obj.__getStageBounds(otherBounds);

		var hitTest = (bounds.width != 0 || bounds.height != 0)
			&& (otherBounds.width != 0 || otherBounds.height != 0)
			&& bounds.left <= otherBounds.right
			&& otherBounds.left <= bounds.right
			&& bounds.top <= otherBounds.bottom
			&& otherBounds.top <= bounds.bottom;

		Rectangle.__pool.release(bounds);
		Rectangle.__pool.release(otherBounds);
		return hitTest;
	}

	/**
		Evaluates the display object to see if it overlaps or intersects with the
		point specified by the `x` and `y` parameters. The
		`x` and `y` parameters specify a point in the
		coordinate space of the Stage, not the display object container that
		contains the display object (unless that display object container is the
		Stage).

		@param x         The _x_ coordinate to test against this object.
		@param y         The _y_ coordinate to test against this object.
		@param shapeFlag Whether to check against the actual pixels of the object
						(`true`) or the bounding box
						(`false`).
		@return `true` if the display object overlaps or intersects
				with the specified point; `false` otherwise.
	**/
	public function hitTestPoint(x:Float, y:Float, shapeFlag:Bool = false):Bool
	{
		return stage != null && __hitTestPoint(x, y, shapeFlag);
	}

	/**
		Calling the `invalidate()` method signals to have the current object
		redrawn the next time the object is eligible to be rendered.
	**/
	public function invalidate():Void
	{
		__setRenderDirty();
	}

	/**
		Converts the `point` object from the display object's (local)
		coordinates to the Stage (global) coordinates.

		This method allows you to convert any given _x_ and _y_
		coordinates from values that are relative to the origin (0,0) of a
		specific display object (local coordinates) to values that are relative to
		the origin of the Stage (global coordinates).

		To use this method, first create an instance of the Point class. The
		_x_ and _y_ values that you assign represent local coordinates
		because they relate to the origin of the display object.

		You then pass the Point instance that you created as the parameter to
		the `localToGlobal()` method. The method returns a new Point
		object with _x_ and _y_ values that relate to the origin of the
		Stage instead of the origin of the display object.

		@param point The name or identifier of a point created with the Point
					 class, specifying the _x_ and _y_ coordinates as
					 properties.
		@return A Point object with coordinates relative to the Stage.
	**/
	public function localToGlobal(point:Point):Point
	{
		if (point == null)
		{
			throw new TypeError("Error #2007: Parameter point must be non-null.", 2007);
		}

		return __getRenderTransform().transformPoint(point);
	}

	/**
		Converts a three-dimensional point of the three-dimensional display object's (local)
		coordinates to a two-dimensional point in the Stage (global) coordinates.

		For example, you can only use two-dimensional coordinates (x,y) to draw with the
		`display.Graphics` methods. To draw a three-dimensional object, you need to map the
		three-dimensional coordinates of a display object to two-dimensional coordinates. First, create
		a Vector3D object that holds the x-, y-, and z- coordinates of the three-dimensional display
		object. Then pass the Vector3D object to the `local3DToGlobal()` method as the `point3d`
		parameter. The method returns a two-dimensional Point object that can be used with the Graphics
		API to draw the three-dimensional object.

		The point is projected as Flash Player draws it, with the perspective projection of the nearest
		display object, this one included, that has a projection of its own and is not inside a
		three-dimensional display object; the root and the stage always have one. A two-dimensional
		object's projection works in its own coordinate space, a three-dimensional object's in its
		parent's, and the root's and the stage's in the Stage coordinates. Off the display list, with no
		projection above it, the result is (0, 0).

		@param point3d A Vector3D object containing either a three-dimensional point or the coordinates
		of the three-dimensional display object.
		@return A two-dimensional point representing a three-dimensional point in two-dimensional space.
	**/
	public function local3DToGlobal(point3d:Vector3D):Point
	{
		if (point3d == null)
		{
			throw new TypeError("Error #2007: Parameter position must be non-null.", 2007);
		}

		var container = __getProjectionContainer();

		if (container == null)
		{
			return new Point();
		}

		var base = __getProjectionBase(container);
		var center = new Point();
		var focalLength = __getProjectionValues(container, center);

		var position = __getTransform3DTo(base, true).transformVector(point3d);

		// The eye is focalLength in front of the projection center, so z = 0 is drawn at its own size
		var scale = focalLength == Math.POSITIVE_INFINITY ? 1 : focalLength / (focalLength + position.z);
		var global = new Point(center.x + (position.x - center.x) * scale, center.y + (position.y - center.y) * scale);

		if (base != null)
		{
			base.__getRenderTransform().__transformPoint(global);
		}

		return global;
	}

	@SuppressWarnings("checkstyle:Dynamic")
	public override function removeEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false):Void
	{
		super.removeEventListener(type, listener, useCapture);

		switch (type)
		{
			case Event.ACTIVATE, Event.DEACTIVATE, Event.ENTER_FRAME, Event.EXIT_FRAME, Event.FRAME_CONSTRUCTED, Event.RENDER:
				if (!hasEventListener(type))
				{
					if (__broadcastEvents.exists(type))
					{
						__broadcastEvents.get(type).remove(this);
					}
				}

			case RenderEvent.CLEAR_DOM, RenderEvent.RENDER_CAIRO, RenderEvent.RENDER_CANVAS, RenderEvent.RENDER_DOM, RenderEvent.RENDER_OPENGL:
				if (!hasEventListener(RenderEvent.CLEAR_DOM)
					&& !hasEventListener(RenderEvent.RENDER_CAIRO)
					&& !hasEventListener(RenderEvent.RENDER_CANVAS)
					&& !hasEventListener(RenderEvent.RENDER_DOM)
					&& !hasEventListener(RenderEvent.RENDER_OPENGL))
				{
					__customRenderEvent = null;
				}

			default:
		}
	}

	@:noCompletion private static inline function __calculateAbsoluteTransform(local:Matrix, parentTransform:Matrix, target:Matrix):Void
	{
		target.a = local.a * parentTransform.a + local.b * parentTransform.c;
		target.b = local.a * parentTransform.b + local.b * parentTransform.d;
		target.c = local.c * parentTransform.a + local.d * parentTransform.c;
		target.d = local.c * parentTransform.b + local.d * parentTransform.d;
		target.tx = local.tx * parentTransform.a + local.ty * parentTransform.c + parentTransform.tx;
		target.ty = local.tx * parentTransform.b + local.ty * parentTransform.d + parentTransform.ty;
	}

	@:noCompletion private function __cleanup():Void
	{
		__cairo = null;

		#if (js && html5)
		if (__canvas != null)
		{
			__canvas.width = 0;
			__canvas.height = 0;
			__canvas = null;
		}

		if (__context != null)
		{
			__context.clearRect(0, 0, 0, 0);
			__context = null;
		}
		#end

		if (__graphics != null)
		{
			__graphics.__cleanup();
		}

		CacheBitmapMask.remove(this);

		if (__cacheBitmap != null)
		{
			__cacheBitmap.__cleanup();
			__cacheBitmap = null;
		}

		__disposeCacheBitmapData();

		__disposeBlendRenderers();
	}

	// Nothing else holds these bitmaps, so their textures are freed at once: the garbage collector does not know how large
	// they are, and may leave them for long
	@:noCompletion private function __disposeCacheBitmapData():Void
	{
		if (__cacheBitmapData != null) __cacheBitmapData.__disposeWithTexture();
		__cacheBitmapData = null;
		__disposeFilterBitmapData();
	}

	@:noCompletion private function __disposeFilterBitmapData():Void
	{
		if (__cacheBitmapData2 != null) __cacheBitmapData2.__disposeWithTexture();
		if (__cacheBitmapData3 != null) __cacheBitmapData3.__disposeWithTexture();
		__cacheBitmapData2 = null;
		__cacheBitmapData3 = null;
	}

	@:noCompletion private function __dispatch(event:Event):Bool
	{
		if (__eventMap != null && hasEventListener(event.type))
		{
			return super.__dispatchEvent(event);
		}

		return true;
	}

	@:noCompletion private function __dispatchChildren(event:Event):Void {}

	@:noCompletion private function __displayContextMenu(event:Event):Void {}

	@:noCompletion private override function __dispatchEvent(event:Event):Bool
	{
		var parent = event.bubbles ? this.parent : null;
		var atTargetResult = super.__dispatchEvent(event);

		if (event.type == MouseEvent.CONTEXT_MENU)
		{
			__displayContextMenu(event);
		}

		if (event.__isCanceled)
		{
			return atTargetResult;
		}

		var bubblingResult = true;
		if (parent != null && parent != this)
		{
			event.eventPhase = EventPhase.BUBBLING_PHASE;

			if (event.target == null)
			{
				event.target = this;
			}

			bubblingResult = parent.__dispatchEvent(event);
		}

		return atTargetResult && bubblingResult;
	}

	@:noCompletion private function __dispatchWithCapture(event:Event):Bool
	{
		if (event.target == null)
		{
			event.target = this;
		}

		var capturingResult = true;
		if (parent != null)
		{
			// The event may have been stopped earlier, when it was dispatched to another object or before.
			// Only a listener that stops it now, while capturing, keeps it from the target.
			var wasCanceled = event.__isCanceled;
			event.__isCanceled = false;

			event.eventPhase = CAPTURING_PHASE;

			if (parent == stage)
			{
				capturingResult = parent.__dispatch(event);
			}
			else
			{
				var stack = __tempStack.get();
				var parent = parent;
				var i = 0;

				while (parent != null)
				{
					stack[i] = parent;
					parent = parent.parent;
					i++;
				}

				for (j in 0...i)
				{
					capturingResult = stack[i - j - 1].__dispatch(event) && capturingResult;
				}

				__tempStack.release(stack);
			}

			if (event.__isCanceled)
			{
				return capturingResult;
			}

			event.__isCanceled = wasCanceled;
		}

		event.eventPhase = AT_TARGET;

		var atTargetResult = __dispatchEvent(event);

		return capturingResult && atTargetResult;
	}

	@:noCompletion private function __disposeBlendRenderers():Void
	{
		if (__blendRenderer != null)
		{
			__blendRenderer.dispose();
			__blendRenderer = null;
		}

		__softwareBlendMode = null;
	}

	@:noCompletion private function __enterFrame(deltaTime:Int):Void {}

	@:noCompletion private function __getBounds(rect:Rectangle, matrix:Matrix):Void
	{
		if (__graphics != null
			&& !__getBounds3D(rect, __graphics.__getLogicalBounds()))
		{
			__graphics.__getBounds(rect, matrix);
		}
	}

	// During getBounds(), width and height, expands `rect` by where an object drawn in 3D draws `local`, its
	// own bounds, in the space measured in: as AIR measures it, the box of the projected corners on the
	// Stage, and the box of that box in that space (through its parent's space, when it is measured as a part
	// of a 2D container). False for an object not drawn in 3D, or measured in its own space or in a space
	// that is itself in 3D, which is measured flat.
	@:noCompletion private function __getBounds3D(rect:Rectangle, local:Rectangle):Bool
	{
		var target = __boundsTarget;
		if (target == null || target == this) return false;

		// getBounds() brings this object's transforms up to date, not its children's
		__getRenderTransform();
		if (__renderTransform3D == null) return false;
		target.__getRenderTransform();
		if (target.__renderTransform3D != null) return false;
		if (local == null) return true;

		var inverse = Matrix.__pool.get();
		inverse.copyFrom(target.__renderTransform);
		inverse.invert();

		var bounds = Rectangle.__pool.get();

		if (__getDrawnBounds3D(local, bounds))
		{
			if (this != __boundsObject && parent != null && parent != target && parent.__renderTransform3D == null)
			{
				// As AIR 32 measures a 2D container with this inside: the box in the parent's space first,
				// then the box of that box in the target's
				var toParent = Matrix.__pool.get();
				toParent.copyFrom(parent.__renderTransform);
				toParent.invert();
				bounds.__transform(bounds, toParent);
				toParent.copyFrom(parent.__renderTransform);
				toParent.concat(inverse);
				bounds.__transform(bounds, toParent);
				Matrix.__pool.release(toParent);
			}
			else
			{
				bounds.__transform(bounds, inverse);
			}

			rect.__expand(bounds.x, bounds.y, bounds.width, bounds.height);
		}

		Rectangle.__pool.release(bounds);
		Matrix.__pool.release(inverse);
		return true;
	}

	// The box of where an object drawn in 3D draws the corners of `local`, its own bounds, in the Stage's
	// space, into `out`; false when no corner is in front of the near plane
	@:noCompletion private function __getDrawnBounds3D(local:Rectangle, out:Rectangle):Bool
	{
		var point = Point.__pool.get();
		var minX = Math.POSITIVE_INFINITY, minY = Math.POSITIVE_INFINITY;
		var maxX = Math.NEGATIVE_INFINITY, maxY = Math.NEGATIVE_INFINITY;

		for (i in 0...4)
		{
			if (__projectRender3D(i == 1 || i == 2 ? local.right : local.x, i < 2 ? local.y : local.bottom, point))
			{
				if (point.x < minX) minX = point.x;
				if (point.x > maxX) maxX = point.x;
				if (point.y < minY) minY = point.y;
				if (point.y > maxY) maxY = point.y;
			}
		}

		Point.__pool.release(point);

		if (minX > maxX)
		{
			return false;
		}

		out.setTo(minX, minY, maxX - minX, maxY - minY);
		return true;
	}

	// The local point under the Stage point (x, y), for hit tests, into a shared point: through the inverse
	// of the render transform, or for an object drawn in 3D, where the line of sight meets its plane as
	// drawn. Null when that is nowhere in front of the near plane. The render transform must be current.
	@:noCompletion private function __getHitPoint(x:Float, y:Float):Point
	{
		var point = __hitPoint;

		if (__renderTransform3D == null)
		{
			point.x = __renderTransform.__transformInverseX(x, y);
			point.y = __renderTransform.__transformInverseY(x, y);
			return point;
		}

		var focalLength = __getProjectionValues(__renderProjection, point);
		var centerX = point.x;
		var centerY = point.y;

		if (__renderProjectionBase != null)
		{
			var transform = __renderProjectionBase.__renderTransform;
			var baseX = transform.__transformInverseX(x, y);
			y = transform.__transformInverseY(x, y);
			x = baseX;
		}

		var matrix = __getPlaneInverse(__renderTransform3D.clone());

		if (matrix == null)
		{
			return null;
		}

		// The line of sight from the eye, focalLength in front of the center, through (x, y, 0), taken into
		// local space, where the plane is z = 0. Along it, w = 1 + z / focalLength is the fraction t of the
		// way from the eye to the screen, and the near plane is at t = 0.05.
		var eye = matrix.transformVector(__getEye(centerX, centerY, focalLength, x, y));
		var screen = matrix.transformVector(new Vector3D(x, y, 0));
		var deltaZ = screen.z - eye.z;

		if (deltaZ == 0)
		{
			return null;
		}

		var t = -eye.z / deltaZ;

		if (t <= 0.05 && focalLength != Math.POSITIVE_INFINITY)
		{
			return null;
		}

		point.x = eye.x + (screen.x - eye.x) * t;
		point.y = eye.y + (screen.y - eye.y) * t;
		return point;
	}

	// Inverts `matrix`, to find points of the plane z = 0 before it. What it does to z makes no difference to
	// them, so one that only flattens z has an inverse for them too. Null when it draws the plane as a line.
	@:noCompletion private static function __getPlaneInverse(matrix:Matrix3D):Matrix3D
	{
		if (matrix.invert()) return matrix;

		matrix = __getFullFrame(matrix, new Vector3D(1, 1, 0));
		return matrix.invert() ? matrix : null;
	}

	// A point on the line of sight through (x, y, 0): the eye, or with no perspective, one straight before it
	@:noCompletion private static function __getEye(centerX:Float, centerY:Float, focalLength:Float, x:Float, y:Float):Vector3D
	{
		return focalLength == Math.POSITIVE_INFINITY ? new Vector3D(x, y, -1) : new Vector3D(centerX, centerY, -focalLength);
	}

	@:noCompletion private function __getCursor():MouseCursor
	{
		return null;
	}

	@:noCompletion private function __getFilterBounds(rect:Rectangle, matrix:Matrix):Void
	{
		__getRenderBounds(rect, matrix);
		__addFilterReach(rect);
	}

	// Each filter draws what the ones before it have made, so that they reach further together
	@:noCompletion private function __addFilterReach(rect:Rectangle):Void
	{
		if (__filters == null) return;

		for (filter in __filters)
		{
			rect.x -= filter.__leftExtension;
			rect.y -= filter.__topExtension;
			rect.width += filter.__leftExtension + filter.__rightExtension;
			rect.height += filter.__topExtension + filter.__bottomExtension;
		}
	}

	@:noCompletion private function __getInteractive(stack:Array<DisplayObject>):Bool
	{
		return false;
	}

	@:noCompletion private function __getLocalBounds(rect:Rectangle):Void
	{
		// var cacheX = __transform.tx;
		// var cacheY = __transform.ty;
		// __transform.tx = __transform.ty = 0;

		__getBounds(rect, __transform);

		// __transform.tx = cacheX;
		// __transform.ty = cacheY;

		rect.x -= __transform.tx;
		rect.y -= __transform.ty;
	}

	// The bounds that width and height measure. As AIR 32 measures them, an object drawn in 3D, or with
	// something drawn in 3D inside it, measures where it is drawn, in its parent's space, as
	// getBounds(parent) does. On a stage with no 3D object, nothing more is looked at.
	@:noCompletion private function __getSizeBounds(rect:Rectangle):Void
	{
		var target = __boundsTarget;

		if (parent != null
			&& (__transform3D != null || stage == null || (stage.__transform3DObjects != null && stage.__transform3DObjects.length > 0)))
		{
			__boundsTarget = parent;
		}

		__getLocalBounds(rect);
		__boundsTarget = target;
	}

	@:noCompletion private function __getRenderBounds(rect:Rectangle, matrix:Matrix):Void
	{
		if (__scrollRect == null)
		{
			__getBounds(rect, matrix);
			// what is drawn: a stroke reaches past the bounds Flash reports
			if (__graphics != null) __graphics.__getRenderBounds(rect, matrix);
		}
		else
		{
			// TODO: Should we have smaller bounds if scrollRect is larger than content?

			var r = Rectangle.__pool.get();
			r.copyFrom(__scrollRect);
			r.__transform(r, matrix);
			rect.__expand(r.x, r.y, r.width, r.height);
			Rectangle.__pool.release(r);
		}
	}

	@:noCompletion private function __getRenderTransform():Matrix
	{
		__getWorldTransform();
		return __renderTransform;
	}

	@:noCompletion private function __getWorldTransform():Matrix
	{
		var transformDirty = __transformDirty || __worldTransformInvalid;

		if (transformDirty)
		{
			var list:Array<DisplayObject> = [];
			var current = this;

			if (parent == null)
			{
				__update(true, false);
			}
			else
			{
				while (current != stage)
				{
					list.push(current);
					current = current.parent;

					if (current == null) break;
				}
			}

			var i = list.length;
			while (--i >= 0)
			{
				current = list[i];
				current.__update(true, false);
			}
		}

		return __worldTransform;
	}

	@:noCompletion private function __globalToLocal(global:Point, local:Point):Point
	{
		__getRenderTransform();

		if (global == local)
		{
			__renderTransform.__transformInversePoint(global);
		}
		else
		{
			local.x = __renderTransform.__transformInverseX(global.x, global.y);
			local.y = __renderTransform.__transformInverseY(global.x, global.y);
		}

		return local;
	}

	// The box on the stage, or for an object that is not on it, in the space around its topmost parent
	@:noCompletion private function __getStageBounds(rect:Rectangle):Void
	{
		rect.setEmpty();
		var matrix = Matrix.__pool.get();
		matrix.copyFrom(__getRenderTransform());
		if (__hasClippingScrollRect()) matrix.__translateTransformed(__scrollRect.x, __scrollRect.y);
		__boundsObject = this;
		__boundsTarget = stage;
		__boundsClipped = true;
		__getShownBounds(rect, matrix);
		__boundsClipped = false;
		__boundsObject = null;
		__boundsTarget = null;
		Matrix.__pool.release(matrix);
	}

	// For the hit tests: in place of the bounds of an object with a scrollRect, the box that the scrollRect shows.
	// `matrix` leaves out how far this object is scrolled itself.
	@:noCompletion private function __getShownBounds(rect:Rectangle, matrix:Matrix):Void
	{
		if (__boundsOfVisible && !visible) return;

		if (!__boundsClipped || !__hasClippingScrollRect())
		{
			__getBounds(rect, matrix);
			return;
		}

		if (__getBounds3D(rect, __scrollRect)) return;

		var bounds = Rectangle.__pool.get();
		bounds.setTo(0, 0, __scrollRect.width, __scrollRect.height);
		bounds.__transform(bounds, matrix);
		rect.__expand(bounds.x, bounds.y, bounds.width, bounds.height);
		Rectangle.__pool.release(bounds);
	}

	@:noCompletion private function __hitTest(x:Float, y:Float, shapeFlag:Bool, stack:Array<DisplayObject>, interactiveOnly:Bool, hitObject:DisplayObject):Bool
	{
		if (__graphics != null)
		{
			if (hitObject.__isHiddenFromHitTest() || __isMask) return false;
			if (mask != null && !mask.__hitTestMask(x, y)) return false;

			if (__hitTestGraphics(x, y, shapeFlag))
			{
				if (stack != null && !interactiveOnly)
				{
					stack.push(hitObject);
				}

				return true;
			}
		}

		return false;
	}

	// Without the shape, this tests the one box around the object and all in it. Unlike Flash, it leaves out what is hidden.
	@:noCompletion private function __hitTestPoint(x:Float, y:Float, shapeFlag:Bool):Bool
	{
		if (!visible) return false;

		// Flash takes a point in whole twentieths of a pixel, cut off
		x = (x < 0 ? Math.fceil(x * 20) : Math.ffloor(x * 20)) / 20;
		y = (y < 0 ? Math.fceil(y * 20) : Math.ffloor(y * 20)) / 20;

		var hit:Bool;

		if (shapeFlag)
		{
			// Of the parents, a scrollRect counts, and neither a mask nor whether they are visible
			var container = parent;

			while (container != null)
			{
				if (container.__isClippedAt(x, y)) return false;
				container = container.parent;
			}

			hit = __hitTest(x, y, true, null, false, this);
		}
		else
		{
			var bounds = Rectangle.__pool.get();
			__boundsOfVisible = true;
			__getStageBounds(bounds);
			__boundsOfVisible = false;
			hit = (bounds.width != 0 || bounds.height != 0)
				&& x >= bounds.left
				&& x <= bounds.right
				&& y >= bounds.top
				&& y <= bounds.bottom;
			Rectangle.__pool.release(bounds);
		}

		return hit;
	}

	@:noCompletion private inline function __isHiddenFromHitTest():Bool
	{
		return !visible;
	}

	// Tests the graphics, through the render transform, or on the plane where an object drawn in 3D is drawn
	@:noCompletion private function __hitTestGraphics(x:Float, y:Float, shapeFlag:Bool):Bool
	{
		var transform = __getRenderTransform();
		if (__renderTransform3D == null) return __graphics.__hitTest(x, y, shapeFlag, transform);

		var point = __getHitPoint(x, y);
		return point != null && __graphics.__hitTest(point.x, point.y, true, Matrix.__identity);
	}

	// Whether the scrollRect that clips this object leaves out the Stage point (x, y)
	@:noCompletion private function __isClippedAt(x:Float, y:Float):Bool
	{
		if (!__hasClippingScrollRect()) return false;

		__getRenderTransform();
		var point = __getHitPoint(x, y);
		return point == null || !__scrollRect.containsPoint(point);
	}

	@:noCompletion private function __hitTestMask(x:Float, y:Float):Bool
	{
		if (__graphics != null)
		{
			if (__hitTestGraphics(x, y, true))
			{
				return true;
			}
		}

		return false;
	}

	@:noCompletion private function __readGraphicsData(graphicsData:Vector<IGraphicsData>, recurse:Bool):Void
	{
		if (__graphics != null)
		{
			__graphics.__readGraphicsData(graphicsData);
		}
	}

	@:noCompletion private function __setParentRenderDirty():Void
	{
		var renderParent = __renderParent != null ? __renderParent : parent;
		if (renderParent != null && !renderParent.__renderDirty)
		{
			renderParent.__renderDirty = true;
			renderParent.__setParentRenderDirty();
		}

		if (__isMask) __setMaskTargetDirty();
	}

	// What an object shows changes with its mask, wherever the mask is
	@:noCompletion private function __setMaskTargetDirty():Void
	{
		if (__maskTarget == null) return;
		if (__maskTarget.__cacheBitmapMask != null) __maskTarget.__cacheBitmapMask.isDirty = true;
		__maskTarget.__setParentRenderDirty();
	}

	#if (openfl_enable_experimental_update_queue && !dom)
	@:noCompletion private var _updateQueueFlag:Bool = false;

	@:noCompletion inline private function __setUpdateQueueFlag(add:Bool = true):Void
	{
		if (add)
		{
			if (!_updateQueueFlag)
			{
				_updateQueueFlag = true;
				updateQueue.push(this);
			}
		}
		else
		{
			_updateQueueFlag = false;
			updateQueue.remove(this);
		}
	}
	#end

	@:noCompletion private inline function __setRenderDirty():Void
	{
		if (!__renderDirty)
		{
			__renderDirty = true;
			__setParentRenderDirty();
		}
		else if (__isMask)
		{
			__setMaskTargetDirty();
		}
		#if (openfl_enable_experimental_update_queue && !dom)
		__setUpdateQueueFlag();
		#end
	}

	@:noCompletion private function __setStageReference(stage:Stage):Void
	{
		if (__transform3D != null && this.stage != stage)
		{
			__removeTransform3DObject();
			this.stage = stage;
			__addTransform3DObject();
		}

		this.stage = stage;

		if (stage != null)
		{
			if (Lib.current == this && parent == stage)
			{
				__root = this;
			}
			else if (parent != null)
			{
				__root = parent.__root;
			}
			else if (__renderParent != null)
			{
				__root = __renderParent.__root;
			}
			else
			{
				__root = null;
			}
		}
		else
		{
			__root = null;
		}
	}

	@:noCompletion private function __setTransformDirty():Void
	{
		if (!__transformDirty)
		{
			__transformDirty = true;

			__setWorldTransformInvalid();
			__setParentRenderDirty();
		}
		#if (openfl_enable_experimental_update_queue && !dom)
		__setUpdateQueueFlag();
		#end
	}

	@:noCompletion private function __setWorldTransformInvalid():Void
	{
		__worldTransformInvalid = true;
	}

	@:noCompletion private function __restartMovieClips():Void {}

	@:noCompletion private function __stopAllMovieClips():Void {}

	@:noCompletion private function __update(transformOnly:Bool, updateChildren:Bool):Void
	{
		if (__transform3D != null) __syncTransform3D();

		var renderParent = __renderParent != null ? __renderParent : parent;
		if (__isMask && renderParent == null) renderParent = __maskTarget;
		__renderable = (__visible && __scaleX != 0 && __scaleY != 0 && !__isMask && (renderParent == null || !renderParent.__isMask));
		__updateTransforms();

		#if (openfl_enable_experimental_update_queue && !dom)
		transformOnly = false;
		#end

		// if (updateChildren && __transformDirty) {

		__transformDirty = false;

		// }

		__worldTransformInvalid = false;

		if (!transformOnly)
		{
			if (__supportDOM)
			{
				__renderTransformChanged = !__renderTransform.equals(__renderTransformCache);

				if (__renderTransformCache == null)
				{
					__renderTransformCache = __renderTransform.clone();
				}
				else
				{
					__renderTransformCache.copyFrom(__renderTransform);
				}
			}

			if (renderParent != null)
			{
				if (__supportDOM)
				{
					var worldVisible = (renderParent.__worldVisible && __visible);
					__worldVisibleChanged = (__worldVisible != worldVisible);
					__worldVisible = worldVisible;
				}
				var worldAlpha = __getAlphaMultiplier() * renderParent.__worldAlpha;
				if (__objectTransform != null)
				{
					__worldColorTransform.__copyFrom(__objectTransform.__colorTransform);
					__worldColorTransform.__combine(renderParent.__worldColorTransform);
				}
				else
				{
					__worldColorTransform.__copyFrom(renderParent.__worldColorTransform);
				}
				__updateWorldAlpha(worldAlpha);

				// As in Flash, a parent with a blend mode is blended as a whole, with its children in it
				__worldBlendMode = __blendMode;

				if (__shader == null)
				{
					__worldShader = renderParent.__shader;
				}
				else
				{
					__worldShader = __shader;
				}

				if (__scale9Grid == null)
				{
					__worldScale9Grid = renderParent.__scale9Grid;
				}
				else
				{
					__worldScale9Grid = __scale9Grid;
				}
			}
			else
			{
				if (__supportDOM)
				{
					__worldVisibleChanged = (__worldVisible != __visible);
					__worldVisible = __visible;
				}
				if (__objectTransform != null)
				{
					__worldColorTransform.__copyFrom(__objectTransform.__colorTransform);
				}
				else
				{
					__worldColorTransform.__identity();
				}
				__updateWorldAlpha(__getAlphaMultiplier());

				__worldBlendMode = __blendMode;
				__worldShader = __shader;
				__worldScale9Grid = __scale9Grid;
			}

			// if (updateChildren && __renderDirty) {

			// __renderDirty = false;

			// }
		}

		if (updateChildren && mask != null)
		{
			mask.__update(transformOnly, true);
		}
	}

	@:noCompletion private function __updateTransforms(overrideTransform:Matrix = null):Void
	{
		var overrided = overrideTransform != null;
		var local = overrided ? overrideTransform : __transform;

		if (__worldTransform == null)
		{
			__worldTransform = new Matrix();
		}

		if (__renderTransform == null)
		{
			__renderTransform = new Matrix();
		}

		var renderParent = __renderParent != null ? __renderParent : parent;

		if (!overrided && parent != null)
		{
			__calculateAbsoluteTransform(local, parent.__worldTransform, __worldTransform);
		}
		else
		{
			__worldTransform.copyFrom(local);
		}

		if (!overrided && renderParent != null)
		{
			__calculateAbsoluteTransform(local, renderParent.__renderTransform, __renderTransform);
		}
		else
		{
			__renderTransform.copyFrom(local);
		}

		if (__hasClippingScrollRect())
		{
			__renderTransform.__translateTransformed(-__scrollRect.x, -__scrollRect.y);
		}

		if (!overrided && (__transform3D != null || (renderParent != null && renderParent.__renderTransform3D != null)))
		{
			__updateRenderTransform3D(renderParent);
		}
		else if (__renderTransform3D != null)
		{
			__renderTransform3D = null;
			__renderProjection = null;
			__renderProjectionBase = null;
		}
	}

	// An object inside a 3D object shares its projection and adds its transform to the chain; the topmost
	// 3D object finds the projection as local3DToGlobal() does, or uses the root's off the display list
	@:noCompletion private function __updateRenderTransform3D(renderParent:DisplayObject):Void
	{
		if (__renderTransform3D == null)
		{
			__renderTransform3D = new Matrix3D();
		}

		if (renderParent != null && renderParent.__renderTransform3D != null)
		{
			__renderProjection = renderParent.__renderProjection;
			__renderProjectionBase = renderParent.__renderProjectionBase;

			if (__transform3D != null)
			{
				__syncTransform3D();
				var source = __transform3D.rawData;
				var rawData = __renderTransform3D.rawData;

				for (i in 0...16)
				{
					rawData[i] = source[i];
				}
			}
			else
			{
				// identity() gives the matrix a new rawData
				__renderTransform3D.identity();
				var rawData = __renderTransform3D.rawData;
				rawData[0] = __transform.a;
				rawData[1] = __transform.b;
				rawData[4] = __transform.c;
				rawData[5] = __transform.d;
				rawData[12] = __transform.tx;
				rawData[13] = __transform.ty;
			}

			if (__hasClippingScrollRect())
			{
				__renderTransform3D.prependTranslation(-__scrollRect.x, -__scrollRect.y, 0);
			}

			__renderTransform3D.append(renderParent.__renderTransform3D);
		}
		else
		{
			var container = __getProjectionContainer();
			if (container == null) container = Lib.current;

			__renderProjection = container;
			__renderProjectionBase = container != null ? __getProjectionBase(container) : null;
			__renderTransform3D.copyFrom(__getTransform3DTo(__renderProjectionBase, true));
		}
	}

	// The stage looks at the 3D matrices of its objects before each frame, since a matrix can be changed
	// through its own methods, which do not mark anything dirty
	@:noCompletion private function __addTransform3DObject():Void
	{
		if (stage != null)
		{
			if (stage.__transform3DObjects == null)
			{
				stage.__transform3DObjects = [];
			}

			stage.__transform3DObjects.push(this);
		}
	}

	@:noCompletion private function __removeTransform3DObject():Void
	{
		if (stage != null && stage.__transform3DObjects != null)
		{
			stage.__transform3DObjects.remove(this);
		}
	}

	// Reads the 3D properties back from the 3D matrix, as Matrix3D.decompose() gives them. A matrix that has
	// no inverse has no frame to read: when it became so in place, the properties go back to their defaults
	// and the matrix stays, as in Flash. When it was `assigned`, which Flash refuses, they are read as far as
	// it has them.
	@:noCompletion private function __decomposeTransform3D(assigned:Bool = false):Void
	{
		var rotation = new Vector3D();
		var scale = new Vector3D(1, 1, 1);

		if (__transform3D.__isInvertible())
		{
			__transform3D.__decompose(Orientation3D.EULER_ANGLES, new Vector3D(), rotation, scale);
		}
		else if (assigned)
		{
			__transform3D.__decompose(Orientation3D.EULER_ANGLES, new Vector3D(), rotation, scale);
			__getFullFrame(__transform3D, scale).__decompose(Orientation3D.EULER_ANGLES, new Vector3D(), rotation, new Vector3D());
		}

		__rotationX = rotation.x * 180 / Math.PI;
		__rotationY = rotation.y * 180 / Math.PI;
		__rotationZ = rotation.z * 180 / Math.PI;
		__rotation = __rotationZ;
		__scaleX = scale.x;
		__scaleY = scale.y;
		__scaleZ = scale.z;
	}

	// A copy of `matrix` in which each axis that `scale` gives no length stands at a right angle to the others,
	// so that the angles of those can be read; one next to another such axis is z
	@:noCompletion private static function __getFullFrame(matrix:Matrix3D, scale:Vector3D):Matrix3D
	{
		var result = matrix.clone();
		var rawData = result.rawData;

		// Sets the column at `to` to the cross product of those at `a` and `b`
		inline function cross(to:Int, a:Int, b:Int):Void
		{
			rawData[to] = rawData[a + 1] * rawData[b + 2] - rawData[a + 2] * rawData[b + 1];
			rawData[to + 1] = rawData[a + 2] * rawData[b] - rawData[a] * rawData[b + 2];
			rawData[to + 2] = rawData[a] * rawData[b + 1] - rawData[a + 1] * rawData[b];
		}

		if (scale.z == 0)
		{
			if (scale.x == 0 || scale.y == 0)
			{
				rawData[8] = 0;
				rawData[9] = 0;
				rawData[10] = 1;
			}
			else
			{
				cross(8, 0, 4);
			}
		}

		if (scale.x == 0 && scale.y != 0) cross(0, 4, 8);
		if (scale.y == 0 && scale.x != 0) cross(4, 8, 0);

		return result;
	}

	// Gives back a 2D transform: __transform already holds its x-y part
	@:noCompletion private function __disable3D():Void
	{
		if (__transform3D == null) return;

		__removeTransform3DObject();
		__transform3D.__displayObject = null;
		__transform3D = null;
		__transform3DData = null;
		__unshareTransform3D();
		__rotationX = 0;
		__rotationY = 0;
		__rotationZ = 0;
		__scaleZ = 1;
		__setTransformDirty();
	}

	// Gives the object a 3D transform made of its 2D one, keeping a skew, as setting z does in Flash, which
	// also reads the 3D properties from it: a negative scaleY comes back as a turn about x
	@:noCompletion private function __enable3D():Void
	{
		if (__transform3D != null)
		{
			__syncTransform3D();
			return;
		}

		var matrix = new Matrix3D();
		var rawData = matrix.rawData;
		rawData[0] = __transform.a;
		rawData[1] = __transform.b;
		rawData[4] = __transform.c;
		rawData[5] = __transform.d;
		rawData[12] = __transform.tx;
		rawData[13] = __transform.ty;

		__setTransform3D(matrix);
		__decomposeTransform3D();
	}

	// Copies the x-y part of the 3D matrix to the 2D transform, which bounds, hit tests and the
	// renderers use
	@:noCompletion private function __flattenTransform3D():Void
	{
		var rawData = __transform3D.rawData;
		__transform.a = rawData[0];
		__transform.b = rawData[1];
		__transform.c = rawData[4];
		__transform.d = rawData[5];
		__transform.tx = rawData[12];
		__transform.ty = rawData[13];
	}

	// This object's transform as a 3D matrix, a 2D one taken as it is in the x-y plane
	@:noCompletion private function __getLocalTransform3D():Matrix3D
	{
		if (__transform3D != null)
		{
			__syncTransform3D();
			return __transform3D.clone();
		}

		var matrix = new Matrix3D();
		var rawData = matrix.rawData;
		rawData[0] = __transform.a;
		rawData[1] = __transform.b;
		rawData[4] = __transform.c;
		rawData[5] = __transform.d;
		rawData[12] = __transform.tx;
		rawData[13] = __transform.ty;
		return matrix;
	}

	// The projection this object sets, or the default that the stage and the root have, which is stored when
	// it is asked for, as in Flash, so that it can be changed
	@:noCompletion private function __getPerspectiveProjection():PerspectiveProjection
	{
		if (__perspectiveProjection != null || !__hasDefaultPerspectiveProjection())
		{
			return __perspectiveProjection;
		}

		var projection = new PerspectiveProjection();

		if (stage != this)
		{
			// The root's projection is centered in the content
			PerspectiveProjection.__getContentSize(projection.__projectionCenter);
			projection.__projectionCenter.setTo(projection.__projectionCenter.x / 2, projection.__projectionCenter.y / 2);
		}

		__perspectiveProjection = projection;
		return projection;
	}

	// The object whose perspective projection draws this one, as AIR 32 draws: the nearest, this one
	// included, that has a projection of its own and is not inside a 3D object (one with a 3D transform);
	// the root and the stage always have one. Null off the display list with no projection on the way.
	@:noCompletion private function __getProjectionContainer():DisplayObject
	{
		// A projection below the topmost 3D object is inside 3D, so the search starts there
		var start = this;
		var current:DisplayObject = parent;

		while (current != null)
		{
			if (current.__transform3D != null)
			{
				start = current;
			}

			current = current.parent;
		}

		current = start;

		while (current != null)
		{
			if (current.__perspectiveProjection != null || current.__hasDefaultPerspectiveProjection())
			{
				return current;
			}

			current = current.parent;
		}

		return null;
	}

	// The object whose coordinate space `container`'s projection works in, or null for the Stage's: a 2D
	// object's own, a 3D object's parent's, and the Stage's for the root and the stage
	@:noCompletion private static function __getProjectionBase(container:DisplayObject):DisplayObject
	{
		if (container.__hasDefaultPerspectiveProjection())
		{
			return null;
		}

		return container.__transform3D != null ? container.parent : container;
	}

	// The center of the projection that `container` has, in its space, into `center`, and the focal length
	// it draws with: measured against the content's width for every projection, the stage's own included,
	// though the stage's focalLength property measures against 500. A null container gives the default
	// projection of an object that has no stage. An angle or a focal length that Flash refuses gives no
	// perspective: a focal length of Infinity.
	@:noCompletion private static function __getProjectionValues(container:DisplayObject, center:Point):Float
	{
		PerspectiveProjection.__getContentSize(center);
		var width = center.x;
		var projection = container != null ? container.__perspectiveProjection : null;

		if (projection != null && projection.__projectionCenter != null)
		{
			center.copyFrom(projection.__projectionCenter);
		}
		else if (container != null && container != container.stage)
		{
			// The root's default is centered in the content
			center.setTo(center.x / 2, center.y / 2);
		}
		else
		{
			center.setTo(250, 250);
		}

		var focalLength = PerspectiveProjection.__getFocalLength(projection != null ? projection.__fieldOfView : 55, width);
		return focalLength > 0 ? focalLength : Math.POSITIVE_INFINITY;
	}

	// The scale at which content drawn in 3D is rasterized, as a matrix: the most pixels a unit of `bounds`
	// covers along each pair of its edges once projected, so that a plane leaning toward the viewer stays
	// sharp, and at most 8 pixels a unit, for edges that come close to the eye
	@:noCompletion private function __getRenderScale3D(bounds:Rectangle, displayMatrix:Matrix, out:Matrix):Void
	{
		var corners = [new Point(), new Point(), new Point(), new Point()];
		var drawn = [
			__projectRender3D(bounds.x, bounds.y, corners[0]),
			__projectRender3D(bounds.right, bounds.y, corners[1]),
			__projectRender3D(bounds.right, bounds.bottom, corners[2]),
			__projectRender3D(bounds.x, bounds.bottom, corners[3])
		];

		if (displayMatrix != null)
		{
			for (corner in corners)
			{
				displayMatrix.__transformPoint(corner);
			}
		}

		inline function edge(from:Int, to:Int, length:Float):Float
		{
			return (drawn[from] && drawn[to] && length > 0) ? Point.distance(corners[from], corners[to]) / length : 0;
		}

		var scaleX = Math.max(edge(0, 1, bounds.width), edge(3, 2, bounds.width));
		var scaleY = Math.max(edge(0, 3, bounds.height), edge(1, 2, bounds.height));

		// Past the near plane only one pair of edges may be left to measure
		if (scaleX == 0) scaleX = scaleY;
		if (scaleY == 0) scaleY = scaleX;

		out.setTo(scaleX > 8 ? 8 : scaleX, 0, 0, scaleY > 8 ? 8 : scaleY, 0, 0);
	}

	// Where the local point (x, y, 0) of an object drawn in 3D is drawn, in the Stage's space, into `out`;
	// false when it is nearer than the near plane, focalLength / 20 in front of the eye, where Flash stops
	// drawing
	@:noCompletion private function __projectRender3D(x:Float, y:Float, out:Point):Bool
	{
		var rawData = __renderTransform3D.rawData;
		var focalLength = __getProjectionValues(__renderProjection, out);
		var centerX = out.x;
		var centerY = out.y;

		var w = 1 + (rawData[2] * x + rawData[6] * y + rawData[14]) / focalLength;

		if (w <= 0.05)
		{
			return false;
		}

		out.x = centerX + (rawData[0] * x + rawData[4] * y + rawData[12] - centerX) / w;
		out.y = centerY + (rawData[1] * x + rawData[5] * y + rawData[13] - centerY) / w;

		if (__renderProjectionBase != null)
		{
			__renderProjectionBase.__renderTransform.__transformPoint(out);
		}

		return true;
	}

	// Concatenates the transforms from this object up to `container`, which is left out, or to the top;
	// with `scrollRects`, each object's scrollRect moves its content as it does when drawn (AIR draws a 3D
	// object as if it had none)
	@:noCompletion private function __getTransform3DTo(container:DisplayObject, scrollRects:Bool = false):Matrix3D
	{
		var matrix = new Matrix3D();
		var current = this;

		while (current != null && current != container)
		{
			if (scrollRects && current.__hasClippingScrollRect())
			{
				matrix.appendTranslation(-current.__scrollRect.x, -current.__scrollRect.y, 0);
			}

			matrix.append(current.__getLocalTransform3D());
			current = current.parent;
		}

		return matrix;
	}

	// Whether this object's scrollRect clips and moves its content. A 3D object is drawn whole, as if it
	// had no scrollRect, as AIR 32's CPU renderer draws it (the owner followed it on 2026-12-18); if a Flash
	// Player capture ever shows otherwise, this is the place to change, with the tests that pin it
	// (DisplayObjectProjectionTest.test_scrollRectIn3D and DisplayObject3DRenderTest.test_cachedAndFiltered).
	@:noCompletion private inline function __hasClippingScrollRect():Bool
	{
		return __scrollRect != null && __transform3D == null;
	}

	// Whether an object inside this one has a 3D transform
	// Whether a child, or a child of one, is drawn with its blendShader
	@:noCompletion private function __hasBlendShaderDescendant():Bool
	{
		return false;
	}

	@:noCompletion private function __has3DDescendant():Bool
	{
		return false;
	}

	@:noCompletion private inline function __hasDefaultPerspectiveProjection():Bool
	{
		return stage == this || this == Lib.current;
	}

	// Rebuilds the 3D matrix from the 3D properties, keeping its translation: scale, then rotation about
	// x, y and z, as Matrix3D.recompose() does with Euler angles. Flash does so whenever one of them is set,
	// to the value it has too, so a skew goes. It takes sines and cosines in 32-bit floats, where the cosine
	// of 90 degrees is a little under 0: that decides which of the equal sets of angles is read back later.
	@:noCompletion private function __recomposeTransform3D():Void
	{
		// The renderers look at the turn alone
		__rotation = __normalizeRotation(__rotationZ);

		var radiansX = Matrix3D.__toFloat32(__rotationX * (Math.PI / 180));
		var radiansY = Matrix3D.__toFloat32(__rotationY * (Math.PI / 180));
		var radiansZ = Matrix3D.__toFloat32(__rotationZ * (Math.PI / 180));
		var cosX = Matrix3D.__toFloat32(Math.cos(radiansX)), sinX = Matrix3D.__toFloat32(Math.sin(radiansX));
		var cosY = Matrix3D.__toFloat32(Math.cos(radiansY)), sinY = Matrix3D.__toFloat32(Math.sin(radiansY));
		var cosZ = Matrix3D.__toFloat32(Math.cos(radiansZ)), sinZ = Matrix3D.__toFloat32(Math.sin(radiansZ));

		var rawData = __transform3D.rawData;
		rawData[0] = cosY * cosZ * __scaleX;
		rawData[1] = cosY * sinZ * __scaleX;
		rawData[2] = -sinY * __scaleX;
		rawData[3] = 0;
		rawData[4] = (sinX * sinY * cosZ - cosX * sinZ) * __scaleY;
		rawData[5] = (sinX * sinY * sinZ + cosX * cosZ) * __scaleY;
		rawData[6] = sinX * cosY * __scaleY;
		rawData[7] = 0;
		rawData[8] = (cosX * sinY * cosZ + sinX * sinZ) * __scaleZ;
		rawData[9] = (cosX * sinY * sinZ - sinX * cosZ) * __scaleZ;
		rawData[10] = cosX * cosY * __scaleZ;
		rawData[11] = 0;
		rawData[15] = 1;

		if (__transform3DOwn != null)
		{
			for (i in 0...16)
			{
				if (i < 12 || i == 15) __transform3DOwn[i] = rawData[i];
			}
		}

		__saveTransform3D();
		__flattenTransform3D();
		__setTransformDirty();
	}

	@:noCompletion private function __saveTransform3D():Void
	{
		__transform3DData = __copyTransform3D(__transform3DData);
	}

	// The 3D matrix's values, into `data` when there is one
	@:noCompletion private function __copyTransform3D(data:Vector<Float>):Vector<Float>
	{
		var rawData = __transform3D.rawData;
		if (data == null) return rawData.concat();

		for (i in 0...16)
		{
			data[i] = rawData[i];
		}

		return data;
	}

	// Makes `matrix`, which stays linked as in Flash, the object's 3D transform
	@:noCompletion private function __setTransform3D(matrix:Matrix3D):Void
	{
		var added = __transform3D == null;
		if (!added) __transform3D.__displayObject = null;
		matrix.__displayObject = this;
		__transform3D = matrix;
		__unshareTransform3D();
		if (added) __addTransform3DObject();

		__saveTransform3D();
		__flattenTransform3D();
		__setTransformDirty();
	}

	@:noCompletion private inline function __setTransform3DElement(index:Int, value:Float):Void
	{
		__transform3D.rawData[index] = value;
		__transform3DData[index] = value;
		if (__transform3DOwn != null) __transform3DOwn[index] = value;
	}

	// The program holds the 3D matrix now, given (`assigned`) or read
	@:noCompletion private function __shareTransform3D(assigned:Bool):Void
	{
		if (assigned || __transform3DOwn == null) __transform3DOwn = __copyTransform3D(__transform3DOwn);
		__saveGivenTransform3D();
	}

	@:noCompletion private function __saveGivenTransform3D():Void
	{
		__transform3DGiven = __copyTransform3D(__transform3DGiven);
		__transform3DRawData = __transform3D.rawData;
	}

	@:noCompletion private function __unshareTransform3D():Void
	{
		__transform3DOwn = null;
		__transform3DGiven = null;
		__transform3DRawData = null;
	}

	// The program gives this object's 3D matrix to another one, which Flash refuses. This one goes on with a
	// matrix of its own, with the values it was given or set itself: what was done to the matrix since is
	// meant for the other object. The matrix gets back what the program left in it where this object wrote.
	@:noCompletion private function __giveUpTransform3D():Void
	{
		var matrix = __transform3D;

		if (matrix.rawData == __transform3DRawData && !__isTransform3DChanged())
		{
			matrix.copyRawDataFrom(__transform3DGiven);
		}

		var own = new Matrix3D();
		own.copyRawDataFrom(__transform3DOwn);
		matrix.__displayObject = null;
		own.__displayObject = this;
		__transform3D = own;
		__unshareTransform3D();

		if (__isTransform3DChanged())
		{
			__saveTransform3D();
			__decomposeTransform3D(true);
			__flattenTransform3D();
			__setTransformDirty();
		}
	}

	// Whether the 3D matrix has other values than when last read
	@:noCompletion private function __isTransform3DChanged():Bool
	{
		var rawData = __transform3D.rawData;
		var data = __transform3DData;

		for (i in 0...16)
		{
			// An angle of Infinity fills the matrix with NaN, which is no change
			if (rawData[i] != data[i] && (rawData[i] == rawData[i] || data[i] == data[i])) return true;
		}

		return false;
	}

	// Takes in changes made to the 3D matrix through its own methods, or to x and y through the 2D
	// transform, as TextField does
	@:noCompletion private function __syncTransform3D():Void
	{
		var changed = __isTransform3DChanged();

		if (__transform3DGiven != null && (changed || __transform3D.rawData != __transform3DRawData))
		{
			__saveGivenTransform3D();
		}

		if (changed)
		{
			__saveTransform3D();
			__decomposeTransform3D();
			__flattenTransform3D();
			__setTransformDirty();
			return;
		}

		var rawData = __transform3D.rawData;

		if (rawData[12] != __transform.tx || rawData[13] != __transform.ty)
		{
			__setTransform3DElement(12, __transform.tx);
			__setTransform3DElement(13, __transform.ty);
		}
	}

	// Sets the width (row 0) or the height (row 1) of a 3D object as Flash does: that row of its matrix is
	// scaled by the new size over the size it is drawn with, and the 3D properties are read back, angles too.
	// Where the object leans, its drawn size only comes near `value`.
	@:noCompletion private function __setSize3D(row:Int, value:Float, size:Float):Void
	{
		__syncTransform3D();

		var rawData = __transform3D.rawData;
		var factor = (size > 0 && value == value) ? value / size : 0;
		__setTransform3DElement(row, rawData[row] * factor);
		__setTransform3DElement(row + 4, rawData[row + 4] * factor);
		__setTransform3DElement(row + 8, rawData[row + 8] * factor);
		__decomposeTransform3D();
		__flattenTransform3D();
		__setTransformDirty();
	}

	// The scale that makes something `size` wide or high `value`. What has no width or no height gets 0, as in Flash. The
	// cosine of 90 degrees isn't quite 0, so a line in a turned child may be a little wide.
	@:noCompletion private static inline function __getScaleOfSize(value:Float, size:Float):Float
	{
		return size > 1e-6 ? value / size : 0;
	}

	#if openfl_flash_strict
	// Sets the width (axis 0) or the height (axis 1) as Flash does: each scale is the size over the size that the object has
	// in its parent when both of its scales are 1. So the other scale of a turned or skewed object changes too, mirrors are
	// taken away, and the object only comes near `value`.
	@:noCompletion private function __setSizeStrict(axis:Int, value:Float):Void
	{
		var size = Rectangle.__pool.get();
		var unscaledSize = Rectangle.__pool.get();
		var unscaled = Matrix.__pool.get();

		var c = __transform.c;
		var d = __transform.d;
		__setYAxis(1);
		unscaled.setTo(__rotationCosine, __rotationSine, __transform.c, __transform.d, 0, 0);
		__transform.c = c;
		__transform.d = d;

		__getBounds(size, __transform);
		__getBounds(unscaledSize, unscaled);

		scaleX = __getScaleOfSize(axis == 0 ? value : size.width, unscaledSize.width);
		scaleY = __getScaleOfSize(axis == 1 ? value : size.height, unscaledSize.height);

		Rectangle.__pool.release(size);
		Rectangle.__pool.release(unscaledSize);
		Matrix.__pool.release(unscaled);
	}
	#end

	@:noCompletion private function __setMask(value:DisplayObject):Void
	{
		if (value != __mask)
		{
			__setTransformDirty();
			__setRenderDirty();
		}

		if (__mask != null)
		{
			__mask.__isMask = false;
			__mask.__maskTarget = null;
			__mask.__setTransformDirty();
			__mask.__setRenderDirty();
		}

		if (value != null)
		{
			value.__isMask = true;
			value.__maskTarget = this;
			value.__setWorldTransformInvalid();
		}

		if (__cacheBitmap != null && __cacheBitmap.clippingLayer != value)
		{
			// the cache bitmap should not take ownership of the mask, so take
			// advantage of the fact that clipping layers can be shared
			__cacheBitmap.clippingLayer = value;
			if (value != null) value.__maskTarget = this;
		}

		__mask = value;
	}

	// Get & Set Methods
	@:noCompletion private function get_accessibilityProperties():AccessibilityProperties
	{
		return __accessibilityProperties;
	}

	@:noCompletion private function set_accessibilityProperties(value:AccessibilityProperties):AccessibilityProperties
	{
		return __accessibilityProperties = value;
	}

	@:keep @:noCompletion private function get_alpha():Float
	{
		return __alpha;
	}

	@:keep @:noCompletion private function set_alpha(value:Float):Float
	{
		if (value != value) value = 0.0; // flash converts NaN to 0.0
		else if (value > 1.0) value = 1.0;
		else if (value < 0.0) value = 0.0;

		if (value != __alpha)
		{
			// the alpha of a cached mask is in the bitmap of the object that it masks
			if (!cacheAsBitmap) __setRenderDirty();
			else if (__isMask) __setMaskTargetDirty();
		}

		if (__objectTransform != null) __objectTransform.__colorTransform.alphaMultiplier = value;
		return __alpha = value;
	}

	// The alpha stops at 0 and 1, but not the alpha multiplier of a color transform
	@:noCompletion private function __getAlphaMultiplier():Float
	{
		var value = alpha;
		if (__objectTransform != null)
		{
			var multiplier = __objectTransform.__colorTransform.alphaMultiplier;
			if ((multiplier < 0 && value == 0) || (multiplier > 1 && value == 1)) return multiplier;
		}
		return value;
	}

	// Whether something of it may be seen: an alpha offset is added after the alpha
	@:noCompletion private inline function __hasWorldAlpha():Bool
	{
		return __worldAlpha > 0 || __worldColorTransform.alphaOffset > 0;
	}

	@:noCompletion private function __updateWorldAlpha(value:Float):Void
	{
		// not nothing with an alpha offset, as the renderers divide by the alpha of a parent to go without it
		if (value == 0 && __worldColorTransform.alphaOffset != 0) value = 0.000001;
		__worldAlphaChanged = (__worldAlpha != value);
		__worldAlpha = value;
		__worldColorTransform.alphaMultiplier = value;
	}

	@:noCompletion private function get_blendMode():BlendMode
	{
		return __blendMode;
	}

	@:noCompletion private function set_blendMode(value:BlendMode):BlendMode
	{
		if (value == null) value = NORMAL;

		if (value != __blendMode) __setRenderDirty();

		if (value == NORMAL)
		{
			__disposeBlendRenderers();
		}
		else
		{
			__hasBlendModes = true;
		}

		return __blendMode = value;
	}

	@:noCompletion private function set_blendShader(value:Shader):Shader
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter blendShader must be non-null.", 2007);
		}

		if (!Context3DShaderRunner.hasProgram(value))
		{
			throw new TypeError("Error #2007: Parameter data must be non-null.", 2007);
		}

		var copy = Context3DShaderRunner.copy(value);

		if (copy.__inputBitmapData.length < 2)
		{
			throw new ArgumentError("Error #2167: The Shader does not have the required number of inputs for this operation.", 2167);
		}

		Context3DShaderRunner.checkInputs(copy, 2);

		__blendShader = copy;
		__hasBlendModes = true;
		__blendMode = SHADER;
		__setRenderDirty();
		return value;
	}

	@:noCompletion private function get_cacheAsBitmap():Bool
	{
		return (__filters == null ? __cacheAsBitmap : true);
	}

	@:noCompletion private function set_cacheAsBitmap(value:Bool):Bool
	{
		if (value != __cacheAsBitmap)
		{
			__setRenderDirty();
		}

		return __cacheAsBitmap = value;
	}

	@:noCompletion private function get_cacheAsBitmapMatrix():Matrix
	{
		return __cacheAsBitmapMatrix;
	}

	@:noCompletion private function set_cacheAsBitmapMatrix(value:Matrix):Matrix
	{
		__setRenderDirty();
		return __cacheAsBitmapMatrix = (value != null ? value.clone() : value);
	}

	@:noCompletion private function get_filters():Array<BitmapFilter>
	{
		if (__filters == null)
		{
			return new Array();
		}
		else
		{
			return __filters.copy();
		}
	}

	@:noCompletion private function set_filters(value:Array<BitmapFilter>):Array<BitmapFilter>
	{
		if (value != null && value.length > 0)
		{
			var clonedFilters:Array<BitmapFilter> = [];

			for (filter in value)
			{
				// an array that came as Dynamic may hold anything
				if (!#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end(filter, BitmapFilter))
				{
					throw new ArgumentError("Error #2005: Parameter 0 is of the incorrect type. Should be type Filter.", 2005);
				}

				var clonedFilter:BitmapFilter = filter.clone();

				clonedFilter.__renderDirty = true;
				clonedFilters.push(clonedFilter);
			}

			__filters = clonedFilters;
			// __updateFilters = true;
			__setRenderDirty();
		}
		else if (__filters != null)
		{
			__filters = null;
			// __updateFilters = false;
			__setRenderDirty();
		}

		return value;
	}

	@:keep @:noCompletion private function get_height():Float
	{
		var rect = Rectangle.__pool.get();
		__getSizeBounds(rect);
		var height = rect.height;
		Rectangle.__pool.release(rect);
		return height;
	}

	@:keep @:noCompletion private function set_height(value:Float):Float
	{
		if (__transform3D != null)
		{
			__setSize3D(1, value, get_height());
			return value;
		}

		if (Math.isNaN(value)) return value;

		#if openfl_flash_strict
		if (value >= 0) __setSizeStrict(1, value);
		#else
		var rect = Rectangle.__pool.get();
		var matrix = Matrix.__pool.get();
		matrix.identity();

		__getBounds(rect, matrix);

		if (value != rect.height)
		{
			scaleY = __getScaleOfSize(value, rect.height);
		}
		else
		{
			scaleY = 1;
		}

		Rectangle.__pool.release(rect);
		Matrix.__pool.release(matrix);
		#end

		return value;
	}

	@:noCompletion private function get_loaderInfo():LoaderInfo
	{
		// the content a Loader loaded keeps its own, on the display list or not
		if (__loaderInfo != null)
		{
			return __loaderInfo;
		}

		if (stage != null)
		{
			return Lib.current.__loaderInfo;
		}

		return null;
	}

	@:noCompletion private function get_mask():DisplayObject
	{
		return __mask;
	}

	@:noCompletion private function set_mask(value:DisplayObject):DisplayObject
	{
		// no object is its own mask
		if (value == __mask || value == this)
		{
			return __mask;
		}

		if (value != null)
		{
			if (value.__maskTarget != null)
			{
				// a single mask cannot be applied to more than one display object,
				// so if the new mask already has a target, remove the mask
				value.__maskTarget.mask = null;
			}

			// a mask has no mask of its own, so the one that was set last is kept. The clipping layers of a
			// timeline are apart from this.
			if (value.__mask != null && !value.__hasClippingLayer) value.mask = null;
			if (__maskTarget != null && !__maskTarget.__hasClippingLayer) __maskTarget.mask = null;
		}

		__setMask(value);

		return __mask;
	}

	@:noCompletion private function get_metaData():Dynamic
	{
		return __metaData;
	}

	@:noCompletion private function set_metaData(value:Dynamic):Dynamic
	{
		return __metaData = value;
	}

	@:noCompletion private function get_clippingLayer():DisplayObject
	{
		if (!__hasClippingLayer)
		{
			return null;
		}
		return __mask;
	}

	@:noCompletion private function set_clippingLayer(value:DisplayObject):DisplayObject
	{
		__hasClippingLayer = value != null;
		__setMask(value);
		return __mask;
	}

	@:noCompletion private function get_mouseX():Float
	{
		var stage = this.stage != null ? this.stage : Lib.current.stage;
		if (stage == null)
		{
			return 0.0;
		}
		return __getRenderTransform().__transformInverseX(stage.__mouseX, stage.__mouseY);
	}

	@:noCompletion private function get_mouseY():Float
	{
		var stage = this.stage != null ? this.stage : Lib.current.stage;
		if (stage == null)
		{
			return 0.0;
		}
		return __getRenderTransform().__transformInverseY(stage.__mouseX, stage.__mouseY);
	}

	@:noCompletion private function get_name():String
	{
		return __name;
	}

	@:noCompletion private function set_name(value:String):String
	{
		return __name = value;
	}

	@:noCompletion private function get_opaqueBackground():Null<Int>
	{
		return __opaqueBackground;
	}

	@:noCompletion private function set_opaqueBackground(value:Null<Int>):Null<Int>
	{
		// it has no alpha
		if (value != null) value = value & 0xFFFFFF;
		if (value != __opaqueBackground) __setRenderDirty();
		return __opaqueBackground = value;
	}

	@:noCompletion private function get_root():DisplayObject
	{
		return __root;
	}

	@:keep @:noCompletion private function get_rotation():Float
	{
		if (__transform3D != null)
		{
			__syncTransform3D();
			return __rotationZ;
		}

		return __rotation;
	}

	// The angle of a 3D object is kept as it is set, past a full turn too; Flash takes NaN as 0
	@:noCompletion private static inline function __checkAngle3D(value:Float):Float
	{
		return value == value ? value : 0;
	}

	// Flash keeps a scale of a 3D object away from 0, so that its matrix has an inverse; NaN too
	@:noCompletion private static function __checkScale3D(value:Float):Float
	{
		return Math.abs(value) >= 1.175494351e-36 ? value : 1.175494351e-36;
	}

	@:noCompletion private function __normalizeRotation(value:Float):Float
	{
		value = value % 360.0;
		if (value > 180.0)
		{
			value -= 360.0;
		}
		else if (value < -180.0)
		{
			value += 360.0;
		}
		return value;
	}

	@:keep @:noCompletion private function set_rotation(value:Float):Float
	{
		// A 3D object's rotation is its rotationZ
		if (__transform3D != null) return set_rotationZ(value);

		if (value != __rotation)
		{
			value = value % 360.0;
			if (value > 180.0)
			{
				value -= 360.0;
			}
			else if (value < -180.0)
			{
				value += 360.0;
			}

			__rotation = value;
			var radians = __rotation * (Math.PI / 180);
			// as in Flash, NaN is kept, and draws as a rotation of 0 or a scale of 0
			if (Math.isNaN(radians)) radians = 0;
			__rotationSine = Math.sin(radians);
			__rotationCosine = Math.cos(radians);

			var scaleX = Math.isNaN(__scaleX) ? 0 : __scaleX;
			var scaleY = Math.isNaN(__scaleY) ? 0 : __scaleY;
			__transform.a = __rotationCosine * scaleX;
			__transform.b = __rotationSine * scaleX;
			__setYAxis(scaleY);

			__setTransformDirty();
		}

		return value;
	}

	@:keep @:noCompletion private function get_rotationX():Float
	{
		if (__transform3D != null) __syncTransform3D();
		return __rotationX;
	}

	@:keep @:noCompletion private function set_rotationX(value:Float):Float
	{
		__enable3D();
		__rotationX = __checkAngle3D(value);
		__recomposeTransform3D();
		return value;
	}

	@:keep @:noCompletion private function get_rotationY():Float
	{
		if (__transform3D != null) __syncTransform3D();
		return __rotationY;
	}

	@:keep @:noCompletion private function set_rotationY(value:Float):Float
	{
		__enable3D();
		__rotationY = __checkAngle3D(value);
		__recomposeTransform3D();
		return value;
	}

	@:keep @:noCompletion private function get_rotationZ():Float
	{
		// A 2D object's rotation is not its rotationZ, which stays 0
		if (__transform3D != null) __syncTransform3D();
		return __rotationZ;
	}

	@:keep @:noCompletion private function set_rotationZ(value:Float):Float
	{
		__enable3D();
		__rotationZ = __checkAngle3D(value);
		__recomposeTransform3D();
		return value;
	}

	@:noCompletion private function get_scale9Grid():Rectangle
	{
		if (__scale9Grid == null)
		{
			return null;
		}

		return __scale9Grid.clone();
	}

	@:noCompletion private function set_scale9Grid(value:Rectangle):Rectangle
	{
		if (value == null && __scale9Grid == null) return value;
		if (value != null && __scale9Grid != null && __scale9Grid.equals(value)) return value;

		if (value != null)
		{
			if (__scale9Grid == null) __scale9Grid = new Rectangle();
			__scale9Grid.copyFrom(value);
		}
		else
		{
			__scale9Grid = null;
		}

		__setRenderDirty();

		return value;
	}

	@:keep @:noCompletion private function get_scaleX():Float
	{
		if (__transform3D != null) __syncTransform3D();
		return __scaleX;
	}

	@:keep @:noCompletion private function set_scaleX(value:Float):Float
	{
		if (__transform3D != null)
		{
			__syncTransform3D();
			__scaleX = __checkScale3D(value);
			__recomposeTransform3D();
			return value;
		}

		if (value != __scaleX)
		{
			__scaleX = value;
			var scale = Math.isNaN(value) ? 0 : value;

			if (__rotation == 0)
			{
				if (scale != __transform.a) __setTransformDirty();
				__transform.a = scale;
			}
			else
			{
				var a = __rotationCosine * scale;
				var b = __rotationSine * scale;

				if (__transform.a != a || __transform.b != b)
				{
					__setTransformDirty();
				}

				__transform.a = a;
				__transform.b = b;
			}
		}

		return value;
	}

	// Flash uses the scale9Grid only of an object that is not turned, skewed or mirrored. Less than 0.02 degrees are allowed.
	@:noCompletion private function __isUpright():Bool
	{
		return Math.abs(__rotation) < 0.02 && Math.abs(__skew) < 0.02 * Math.PI / 180 && __scaleX > 0 && __scaleY > 0;
	}

	// Reads the rotation, the scales and the skew from a matrix as Flash does. The rotation is the angle of the x axis, and
	// a mirrored matrix has a scaleY below 0.
	@:noCompletion private function __setAxes(a:Float, b:Float, c:Float, d:Float):Void
	{
		__skew = 0;

		// The sine of half a turn isn't quite 0
		if (Math.abs(b) < 1e-9 && Math.abs(c) < 1e-9)
		{
			// The only one where Flash mirrors x is a matrix that isn't turned
			var isTurned = a < 0 && d <= 0;
			__scaleX = isTurned ? -a : a;
			__scaleY = isTurned ? -d : d;
			__rotation = isTurned ? 180 : 0;
			__rotationSine = 0;
			__rotationCosine = isTurned ? -1 : 1;
			return;
		}

		__scaleX = Math.sqrt(a * a + b * b);
		__scaleY = Math.sqrt(c * c + d * d);

		var radians:Float;
		if (__scaleX == 0)
		{
			// Without an x axis the y axis has the rotation. In Flash it is 0 then, and the y axis turns when scaleX is set.
			radians = Math.atan2(-c, d);
			__rotationSine = -c / __scaleY;
			__rotationCosine = d / __scaleY;
		}
		else
		{
			// Of b, -0 would give half a turn the other way
			radians = b == 0 ? (a < 0 ? Math.PI : 0) : Math.atan2(b, a);
			__rotationSine = b / __scaleX;
			__rotationCosine = a / __scaleX;

			if (a * d - b * c < 0) __scaleY = -__scaleY;
			if (__scaleY != 0 && Math.abs(a * c + b * d) > 1e-9 * __scaleX * Math.abs(__scaleY))
			{
				__skew = (__scaleY < 0 ? Math.atan2(c, -d) : Math.atan2(-c, d)) - radians;
			}
		}
		__rotation = radians * (180 / Math.PI);
	}

	// As in Flash, the angle between the axes of a skewed matrix stays when the rotation or a scale is set
	@:noCompletion private function __setYAxis(scale:Float):Void
	{
		var sine = __rotationSine;
		var cosine = __rotationCosine;
		if (__skew != 0)
		{
			var skewSine = Math.sin(__skew);
			var skewCosine = Math.cos(__skew);
			sine = __rotationSine * skewCosine + __rotationCosine * skewSine;
			cosine = __rotationCosine * skewCosine - __rotationSine * skewSine;
		}

		__transform.c = -sine * scale;
		__transform.d = cosine * scale;
	}

	@:keep @:noCompletion private function get_scaleY():Float
	{
		if (__transform3D != null) __syncTransform3D();
		return __scaleY;
	}

	@:keep @:noCompletion private function set_scaleY(value:Float):Float
	{
		if (__transform3D != null)
		{
			__syncTransform3D();
			__scaleY = __checkScale3D(value);
			__recomposeTransform3D();
			return value;
		}

		if (value != __scaleY)
		{
			__scaleY = value;
			var scale = Math.isNaN(value) ? 0 : value;

			if (__rotation == 0 && __skew == 0)
			{
				if (scale != __transform.d) __setTransformDirty();
				__transform.d = scale;
			}
			else
			{
				var c = __transform.c;
				var d = __transform.d;
				__setYAxis(scale);

				if (__transform.d != d || __transform.c != c)
				{
					__setTransformDirty();
				}
			}
		}

		return value;
	}

	@:keep @:noCompletion private function get_scaleZ():Float
	{
		if (__transform3D != null) __syncTransform3D();
		return __scaleZ;
	}

	@:keep @:noCompletion private function set_scaleZ(value:Float):Float
	{
		__enable3D();
		__scaleZ = __checkScale3D(value);
		__recomposeTransform3D();
		return value;
	}

	@:noCompletion private function get_scrollRect():Rectangle
	{
		if (__scrollRect == null)
		{
			return null;
		}

		return __scrollRect.clone();
	}

	@:noCompletion private function set_scrollRect(value:Rectangle):Rectangle
	{
		if (value == null && __scrollRect == null) return value;
		if (value != null && __scrollRect != null && __scrollRect.equals(value)) return value;

		if (value != null)
		{
			if (__scrollRect == null) __scrollRect = new Rectangle();
			__scrollRect.copyFrom(value);
			if (__scrollRect.width < 0.0)
			{
				__scrollRect.width = 0.0;
			}
			if (__scrollRect.height < 0.0)
			{
				__scrollRect.height = 0.0;
			}
		}
		else
		{
			__scrollRect = null;
		}

		__setTransformDirty();

		if (__supportDOM || cacheAsBitmap)
		{
			__setRenderDirty();
		}

		return __scrollRect;
	}

	@:noCompletion private function get_shader():Shader
	{
		return __shader;
	}

	@:noCompletion private function set_shader(value:Shader):Shader
	{
		__shader = value;
		__setRenderDirty();
		return value;
	}

	@:keep @:noCompletion private function get_transform():Transform
	{
		if (__objectTransform == null)
		{
			__objectTransform = new Transform(this);
		}

		return __objectTransform;
	}

	@:keep @:noCompletion private function set_transform(value:Transform):Transform
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter transform must be non-null.", 2007);
		}

		if (__objectTransform == null)
		{
			__objectTransform = new Transform(this);
		}

		__setTransformDirty();

		var source = value.__displayObject;

		if (source.__transform3D != null)
		{
			// Flash gives the object a matrix of its own, and its own transform changes nothing
			if (source != this)
			{
				__setTransform3D(source.__transform3D.clone());

				if (__transform3D.__isInvertible())
				{
					__decomposeTransform3D();
				}
				else
				{
					// The other object has what can be known of such a matrix
					source.__syncTransform3D();
					__rotationX = source.__rotationX;
					__rotationY = source.__rotationY;
					__rotationZ = source.__rotationZ;
					__scaleX = source.__scaleX;
					__scaleY = source.__scaleY;
					__scaleZ = source.__scaleZ;
				}
			}
		}
		else if (__transform3D == null)
		{
			var other = source.__transform;
			__objectTransform.__setTransform(other.a, other.b, other.c, other.d, other.tx, other.ty);
		}
		// Given a 2D object's transform, a 3D object keeps its own in Flash, and only takes the colors

		if (!__objectTransform.__colorTransform.__equals(value.__colorTransform, true)
			|| (!cacheAsBitmap && __objectTransform.__colorTransform.alphaMultiplier != value.__colorTransform.alphaMultiplier))
		{
			__objectTransform.__colorTransform.__copyFrom(value.colorTransform);
			__setRenderDirty();
		}

		return __objectTransform;
	}

	@:noCompletion private function get_visible():Bool
	{
		return __visible;
	}

	@:noCompletion private function set_visible(value:Bool):Bool
	{
		if (value == __visible) return value;

		__visible = value;
		__setRenderDirty();

		if (!value && stage != null && stage.focus != null)
		{
			// Flash takes the focus from what is hidden, and from all in it
			var object:DisplayObject = stage.focus;

			while (object != null && object != this)
			{
				object = object.parent;
			}

			if (object == this) stage.focus = null;
		}

		return value;
	}

	@:keep @:noCompletion private function get_width():Float
	{
		var rect = Rectangle.__pool.get();
		__getSizeBounds(rect);
		var width = rect.width;
		Rectangle.__pool.release(rect);
		return width;
	}

	@:keep @:noCompletion private function set_width(value:Float):Float
	{
		if (__transform3D != null)
		{
			__setSize3D(0, value, get_width());
			return value;
		}

		if (Math.isNaN(value)) return value;

		#if openfl_flash_strict
		if (value >= 0) __setSizeStrict(0, value);
		#else
		var rect = Rectangle.__pool.get();
		var matrix = Matrix.__pool.get();
		matrix.identity();

		__getBounds(rect, matrix);

		if (value != rect.width)
		{
			scaleX = __getScaleOfSize(value, rect.width);
		}
		else
		{
			scaleX = 1;
		}

		Rectangle.__pool.release(rect);
		Matrix.__pool.release(matrix);
		#end

		return value;
	}

	@:keep @:noCompletion private function get_x():Float
	{
		if (__transform3D != null) __syncTransform3D();
		return __transform.tx;
	}

	@:keep @:noCompletion private function set_x(value:Float):Float
	{
		if (value != value) value = 0.0; // flash converts NaN to 0.0
		if (__transform3DGiven != null) __syncTransform3D();
		if (value != __transform.tx) __setTransformDirty();
		// Flash writes x into the 3D matrix at once, also into one the code still holds
		if (__transform3D != null) __setTransform3DElement(12, value);
		return __transform.tx = value;
	}

	@:keep @:noCompletion private function get_y():Float
	{
		if (__transform3D != null) __syncTransform3D();
		return __transform.ty;
	}

	@:keep @:noCompletion private function set_y(value:Float):Float
	{
		if (value != value) value = 0.0; // flash converts NaN to 0.0
		if (__transform3DGiven != null) __syncTransform3D();
		if (value != __transform.ty) __setTransformDirty();
		if (__transform3D != null) __setTransform3DElement(13, value);
		return __transform.ty = value;
	}

	@:keep @:noCompletion private function get_z():Float
	{
		if (__transform3D == null) return 0;
		__syncTransform3D();
		return __transform3D.rawData[14];
	}

	@:keep @:noCompletion private function set_z(value:Float):Float
	{
		if (value != value) value = 0.0;
		__enable3D();
		if (value != __transform3D.rawData[14])
		{
			__setTransform3DElement(14, value);
			__setTransformDirty();
		}
		return value;
	}
}
#else
typedef DisplayObject = flash.display.DisplayObject;
#end
