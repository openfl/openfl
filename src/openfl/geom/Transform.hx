package openfl.geom;

#if !flash
import openfl.display.DisplayObject;
import openfl.errors.TypeError;

/**
	The Transform class provides access to color adjustment properties and two-
	or three-dimensional transformation objects that can be applied to a
	display object. During the transformation, the color or the orientation and
	position of a display object is adjusted (offset) from the current values
	or coordinates to new values or coordinates. The Transform class also
	collects data about color and two-dimensional matrix transformations that
	are applied to a display object and all of its parent objects. You can
	access these combined transformations through the
	`concatenatedColorTransform` and `concatenatedMatrix`
	properties.

	To apply color transformations: create a ColorTransform object, set the
	color adjustments using the object's methods and properties, and then
	assign the `colorTransformation` property of the
	`transform` property of the display object to the new
	ColorTransformation object.

	To apply two-dimensional transformations: create a Matrix object, set
	the matrix's two-dimensional transformation, and then assign the
	`transform.matrix` property of the display object to the new
	Matrix object.

	To apply three-dimensional transformations: start with a
	three-dimensional display object. A three-dimensional display object has a
	`z` property value other than zero. You do not need to create
	the Matrix3D object. For all three-dimensional objects, a Matrix3D object
	is created automatically when you assign a `z` value to a
	display object. You can access the display object's Matrix3D object through
	the display object's `transform` property. Using the methods of
	the Matrix3D class, you can add to or modify the existing transformation
	settings. Also, you can create a custom Matrix3D object, set the custom
	Matrix3D object's transformation elements, and then assign the new Matrix3D
	object to the display object using the `transform.matrix`
	property.

	To modify a perspective projection of the stage or root object: use the
	`transform.matrix` property of the root display object to gain
	access to the PerspectiveProjection object. Or, apply different perspective
	projection properties to a display object by setting the perspective
	projection properties of the display object's parent. The child display
	object inherits the new properties. Specifically, create a
	PerspectiveProjection object and set its properties, then assign the
	PerspectiveProjection object to the `perspectiveProjection`
	property of the parent display object's `transform` property.
	The specified projection transformation then applies to all the display
	object's three-dimensional children.

	Since both PerspectiveProjection and Matrix3D objects perform
	perspective transformations, do not assign both to a display object at the
	same time. Use the PerspectiveProjection object for focal length and
	projection center changes. For more control over the perspective
	transformation, create a perspective projection Matrix3D object.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix3D)
@:access(openfl.geom.PerspectiveProjection)
class Transform
{
	/**
		A ColorTransform object containing values that universally adjust the
		colors in the display object.

		@throws TypeError The colorTransform is null when being set

		@see [Adjusting display object colors](https://books.openfl.org/openfl-developers-guide/display-programming/manipulating-display-objects/adjusting-displayobject-colors.html)
	**/
	public var colorTransform(get, set):ColorTransform;

	/**
		A ColorTransform object representing the combined color transformations
		applied to the display object and all of its parent objects, back to the
		root level. If different color transformations have been applied at
		different levels, all of those transformations are concatenated into one
		ColorTransform object for this property.
	**/
	public var concatenatedColorTransform(default, null):ColorTransform;

	/**
		A Matrix object representing the combined transformation matrixes of the
		display object and all of its parent objects, back to the root level. If
		different transformation matrixes have been applied at different levels,
		all of those matrixes are concatenated into one matrix for this property.
		Also, for resizeable SWF content running in the browser, this property
		factors in the difference between stage coordinates and window coordinates
		due to window resizing. Thus, the property converts local coordinates to
		window coordinates, which may not be the same coordinate space as that of
		the Stage.
	**/
	public var concatenatedMatrix(get, never):Matrix;

	/**
		A Matrix object containing values that alter the scaling, rotation, and
		translation of the display object.

		If the `matrix` property is set to a value (not
		`null`), the `matrix3D` property is
		`null`. And if the `matrix3D` property is set to a
		value (not `null`), the `matrix` property is
		`null`.

		Reading the property returns a copy. Setting it gives a three-dimensional
		display object back a two-dimensional transform. Setting it to `null`, as
		Flash Player does, gives a two-dimensional display object a
		three-dimensional transform made of its current matrix.

		@see [Using Matrix objects](https://books.openfl.org/openfl-developers-guide/working-with-geometry/using-matrix-objects.html)
	**/
	public var matrix(get, set):Matrix;

	/**
		Provides access to the Matrix3D object of a three-dimensional display
		object. The Matrix3D object represents a transformation matrix that
		determines the display object's position and orientation. A Matrix3D
		object can also perform perspective projection.

		If the `matrix` property is set to a value (not
		`null`), the `matrix3D` property is
		`null`. And if the `matrix3D` property is set to a
		value (not `null`), the `matrix` property is
		`null`.

		As in Flash Player, the Matrix3D object is the display object's own, not a
		copy: reading the property returns the same object each time, a Matrix3D
		object that is set stays linked to the display object, and changing it,
		for example with `appendRotation()`, changes the display object. Setting
		the property to `null` gives the display object back a two-dimensional
		transform, reset to the identity matrix.

		A Matrix3D object belongs to one display object at a time. When it is set
		on another one, where Flash Player throws an error, it goes on to that one,
		and the first keeps the transform it was given, in a matrix of its own. A
		matrix without an inverse (its `determinant` is 0), which Flash Player
		refuses as well, can be set: an object that it gives no width or height is
		not drawn.
	**/
	public var matrix3D(get, set):Matrix3D;

	/**
		Provides access to the PerspectiveProjection object of a three-dimensional display object.
		The PerspectiveProjection object can be used to modify the perspective transformation of the
		stage or to assign a perspective transformation to all the three-dimensional children of a
		display object.

		Based on the field of view and aspect ratio (dimensions) of the stage, a default
		PerspectiveProjection object is assigned to the root object. An ordinary display object has
		none, and reads `null`, until one is set; setting `null` on the root or the stage gives it
		its default back.

		Setting the property copies the given object. Reading it returns a new object each time, but
		one that changes the display object's projection when its properties are set.
	**/
	public var perspectiveProjection(get, set):PerspectiveProjection;

	/**
		A Rectangle object that defines the bounding rectangle of the display
		object on the stage.
	**/
	public var pixelBounds(default, null):Rectangle;

	@:noCompletion private var __colorTransform:ColorTransform;
	@:noCompletion private var __displayObject:DisplayObject;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(Transform.prototype, {
			"colorTransform": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_colorTransform (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_colorTransform (v); }")
			},
			"concatenatedMatrix": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_concatenatedMatrix (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_concatenatedMatrix (v); }")
			},
			"matrix": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_matrix (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_matrix (v); }")
			},
			"matrix3D": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_matrix3D (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_matrix3D (v); }")
			},
			"perspectiveProjection": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_perspectiveProjection (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_perspectiveProjection (v); }")
			},
		});
	}
	#end

	public function new(displayObject:DisplayObject)
	{
		__colorTransform = new ColorTransform();
		concatenatedColorTransform = new ColorTransform();
		pixelBounds = new Rectangle();

		// Without an object it is the transform of one of its own, where Flash throws an error
		__displayObject = displayObject != null ? displayObject : new DisplayObject();
		__colorTransform.alphaMultiplier = __displayObject.__alpha;
	}

	/**
		Returns a Matrix3D object, which can transform the space of a
		specified display object in relation to the current display object's
		space. You can use the `getRelativeMatrix3D()` method to move one
		three-dimensional display object relative to another three-dimensional
		display object.

		The matrix combines the transforms of both display objects and of their
		ancestors, three-dimensional or not, without any perspective projection.
		Only a three-dimensional display object has one: the display object that
		`relativeTo` names, and the ancestors of both, may be two-dimensional.

		@param relativeTo The display object relative to which the
						  transformation occurs. To get a Matrix3D object
						  relative to the stage, set the parameter to the
						  `root` or `stage` object.
		@return A Matrix3D object that transforms points from the current
				display object's space to the space of the `relativeTo`
				display object, or `null` if the current display object is
				two-dimensional.
		@throws TypeError `relativeTo` is `null`.
	**/
	public function getRelativeMatrix3D(relativeTo:DisplayObject):Matrix3D
	{
		if (relativeTo == null)
		{
			throw new TypeError("Error #2007: Parameter relativeTo must be non-null.", 2007);
		}

		if (__displayObject.__transform3D == null) return null;

		var matrix = __displayObject.__getTransform3DTo(null);
		var inverse = relativeTo.__getTransform3DTo(null);
		inverse.invert();
		matrix.append(inverse);
		return matrix;
	}

	// Get & Set Methods
	@:noCompletion private function get_colorTransform():ColorTransform
	{
		return __colorTransform.__clone();
	}

	@:noCompletion private function set_colorTransform(value:ColorTransform):ColorTransform
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter colorTransform must be non-null.", 2007);
		}

		// TODO: Move this to DisplayObject?
		if (!__colorTransform.__equals(value, false))
		{
			__displayObject.alpha = value.alphaMultiplier;
			// after the alpha, which can't be less than 0 or more than 1
			__colorTransform.__copyFrom(value);

			__displayObject.__setRenderDirty();
		}

		return __colorTransform;
	}

	@:noCompletion private function get_concatenatedMatrix():Matrix
	{
		if (__displayObject.__transform3D != null)
		{
			return null;
		}

		var matrix = __displayObject.__transform.clone();
		var container = __displayObject;

		while (true)
		{
			// A state of a SimpleButton has no parent; Flash counts the button's transform in
			container = container.parent != null ? container.parent : container.__renderParent;
			// Inside a 3D object, Flash goes up to that object, whose own transform no Matrix can hold
			if (container == null || container == container.stage || container.__transform3D != null) break;
			matrix.concat(container.__transform);
		}

		return matrix;
	}

	@:noCompletion private function get_matrix():Matrix
	{
		if (__displayObject.__transform3D == null)
		{
			return __displayObject.__transform.clone();
		}

		return null;
	}

	@:noCompletion private function set_matrix(value:Matrix):Matrix
	{
		if (value == null)
		{
			// Flash keeps the matrix and makes the object 3D
			__displayObject.__enable3D();
			return null;
		}

		var was3D = __displayObject.__transform3D != null;
		__displayObject.__disable3D();
		__setTransform(value.a, value.b, value.c, value.d, value.tx, value.ty, was3D);

		return value;
	}

	@:noCompletion private function get_matrix3D():Matrix3D
	{
		var displayObject = __displayObject;

		if (displayObject.__transform3D != null)
		{
			displayObject.__syncTransform3D();
			displayObject.__shareTransform3D(false);
			return displayObject.__transform3D;
		}

		return null;
	}

	@:noCompletion private function set_matrix3D(value:Matrix3D):Matrix3D
	{
		var displayObject = __displayObject;

		if (value == null)
		{
			// Flash resets a 3D object to the identity matrix; a 2D object is left as it is
			if (displayObject.__transform3D != null)
			{
				displayObject.__disable3D();
				__setTransform(1, 0, 0, 1, 0, 0, true);
			}

			return null;
		}

		if (value == displayObject.__transform3D)
		{
			// The matrix it has already changes nothing, not even an angle past a full turn
			displayObject.__syncTransform3D();
			if (!value.__isInvertible()) displayObject.__decomposeTransform3D(true);
			displayObject.__shareTransform3D(true);
			return value;
		}

		// Flash gives a matrix to one object only, and none that has no inverse. Here the object that had it
		// goes on with one of its own, so that one matrix can be filled and given to one object after another.
		if (value.__displayObject != null)
		{
			value.__displayObject.__giveUpTransform3D();
		}

		displayObject.__setTransform3D(value);
		displayObject.__decomposeTransform3D(true);
		displayObject.__shareTransform3D(true);

		return value;
	}

	@:noCompletion private function get_perspectiveProjection():PerspectiveProjection
	{
		var source = __displayObject.__getPerspectiveProjection();

		if (source == null)
		{
			return null;
		}

		var projection = new PerspectiveProjection();
		projection.__copyFrom(source);
		projection.__displayObject = __displayObject;
		return projection;
	}

	@:noCompletion private function set_perspectiveProjection(value:PerspectiveProjection):PerspectiveProjection
	{
		if (value == null)
		{
			// The stage and the root fall back to their default
			__displayObject.__perspectiveProjection = null;
		}
		else
		{
			var projection = new PerspectiveProjection();
			projection.__fieldOfView = value.fieldOfView;
			projection.__projectionCenter = value.projectionCenter;
			__displayObject.__perspectiveProjection = projection;
		}

		// Which projection draws each object below may change
		__displayObject.__setTransformDirty();
		// That tells the parents to draw again, and not the stage, which has none, or an object kept as a bitmap
		__displayObject.__setRenderDirty();
		return value;
	}

	@:noCompletion private function __setTransform(a:Float, b:Float, c:Float, d:Float, tx:Float, ty:Float, force:Bool = false):Void
	{
		if (__displayObject != null)
		{
			var transform = __displayObject.__transform;
			if (!force && transform.a == a && transform.b == b && transform.c == c && transform.d == d && transform.tx == tx && transform.ty == ty)
			{
				return;
			}

			var scaleX = 0.0;
			var scaleY = 0.0;

			if (b == 0)
			{
				scaleX = a;
			}
			else
			{
				scaleX = Math.sqrt(a * a + b * b);
			}

			if (c == 0)
			{
				scaleY = d;
			}
			else
			{
				scaleY = Math.sqrt(c * c + d * d);
			}

			__displayObject.__scaleX = scaleX;
			__displayObject.__scaleY = scaleY;

			var rotation = (180 / Math.PI) * Math.atan2(d, c) - 90;

			// The setters of a 3D object leave the sine and cosine alone, so leaving 3D recomputes them
			if (force || rotation != __displayObject.__rotation)
			{
				__displayObject.__rotation = rotation;
				var radians = rotation * (Math.PI / 180);
				__displayObject.__rotationSine = Math.sin(radians);
				__displayObject.__rotationCosine = Math.cos(radians);
			}

			transform.a = a;
			transform.b = b;
			transform.c = c;
			transform.d = d;
			transform.tx = tx;
			transform.ty = ty;

			__displayObject.__setTransformDirty();
		}
	}
}
#else
typedef Transform = flash.geom.Transform;
#end
