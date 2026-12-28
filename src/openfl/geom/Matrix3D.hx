package openfl.geom;

#if !flash
import haxe.io.FPHelper;
import openfl.display.DisplayObject;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.Vector;

/**
	The Matrix3D class represents a transformation matrix that determines the position and
	orientation of a three-dimensional (3D) display object. The matrix can perform
	transformation functions including translation (repositioning along the x, y, and z
	axes), rotation, and scaling (resizing). The Matrix3D class can also perform
	perspective projection, which maps points from the 3D coordinate space to a
	two-dimensional (2D) view.

	A single matrix can combine multiple transformations and apply them at once to a 3D
	display object. For example, a matrix can be applied to 3D coordinates to perform a
	rotation followed by a translation.

	When you explicitly set the `z` property or any of the rotation or scaling properties
	of a display object, a corresponding Matrix3D object is automatically created.

	You can access a 3D display object's Matrix3D object through the `transform.matrix3d`
	property. 2D objects do not have a Matrix3D object.

	The value of the `z` property of a 2D object is zero and the value of its `matrix3D`
	property is `null`.

	**Note:** If the same Matrix3D object is assigned to two different display objects, a
	runtime error is thrown.

	The Matrix3D class uses a 4x4 square matrix: a table of four rows and columns of
	numbers that hold the data for the transformation. The first three rows of the matrix
	hold data for each 3D axis (x,y,z). The translation information is in the last column.
	The orientation and scaling data are in the first three columns. The scaling factors
	are the diagonal numbers in the first three columns. Here is a representation of
	Matrix3D elements:

	![Matrix3D elements](/images/Matrix3Delements.jpg)

	You don't need to understand matrix mathematics to use the Matrix3D class. It offers
	specific methods that simplify the task of transformation and projection, such as the
	`appendTranslation()`, `appendRotation()`, or `interpolateTo()` methods. You also can
	use the `decompose()` and `recompose()` methods or the `rawData` property to access
	the underlying matrix elements.

	Display objects cache their axis rotation properties to have separate rotation for
	each axis and to manage the different combinations of rotations. When a method of a
	Matrix3D object is called to transform a display object, the rotation cache of the
	object is invalidated.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Matrix3D
{
	/**
		A Number that determines whether a matrix is invertible.

		A Matrix3D object must be invertible. You can use the `determinant` property to make
		sure that a Matrix3D object is invertible. If determinant is zero, an inverse of
		the matrix does not exist. For example, if an entire row or column of a matrix is
		zero or if two rows or columns are equal, the determinant is zero. Determinant is
		also used to solve a series of equations.

		Only a square matrix, like the Matrix3D class, has a determinant.
	**/
	public var determinant(get, never):Float;

	/**
		A Vector3D object that holds the position, the 3D coordinate (x,y,z) of a display
		object within the transformation's frame of reference. The `position` property
		provides immediate access to the translation vector of the display object's
		matrix without needing to decompose and recompose the matrix.

		With the `position` property, you can get and set the translation elements of the
		transformation matrix.
	**/
	public var position(get, set):Vector3D;

	/**
		A Vector of 16 Numbers, where every four elements is a column of a 4x4 matrix.

		Setting `rawData` copies the numbers, so that later changes of the Vector do not
		change the matrix. A Vector that does not have exactly 16 numbers, or `null`, is
		ignored.
	**/
	public var rawData(default, set):Vector<Float>;

	// The display object whose transform this matrix is: Flash gives a matrix to no more than one
	@:noCompletion private var __displayObject:DisplayObject;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(Matrix3D.prototype, {
			"determinant": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_determinant (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_determinant (v); }")
			},
			"position": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_position (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_position (v); }")
			},
		});
	}
	#end

	public function new(v:Vector<Float> = null)
	{
		if (v != null && v.length == 16)
		{
			rawData = v;
		}
		else
		{
			rawData = new Vector<Float>([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0]);
		}
	}

	/**
		A Vector of 16 Numbers, where every four elements is a column of a 4x4 matrix.

		An exception is thrown if the `rawData` property is set to a matrix that is not
		invertible. The Matrix3D object must be invertible. If a non-invertible matrix is
		needed, create a subclass of the Matrix3D object.
	**/
	public function append(lhs:Matrix3D):Void
	{
		if (lhs == null)
		{
			throw new TypeError("Error #2007: Parameter lhs must be non-null.", 2007);
		}

		var m111:Float = this.rawData[0],
			m121:Float = this.rawData[4],
			m131:Float = this.rawData[8],
			m141:Float = this.rawData[12],
			m112:Float = this.rawData[1],
			m122:Float = this.rawData[5],
			m132:Float = this.rawData[9],
			m142:Float = this.rawData[13],
			m113:Float = this.rawData[2],
			m123:Float = this.rawData[6],
			m133:Float = this.rawData[10],
			m143:Float = this.rawData[14],
			m114:Float = this.rawData[3],
			m124:Float = this.rawData[7],
			m134:Float = this.rawData[11],
			m144:Float = this.rawData[15],
			m211:Float = lhs.rawData[0],
			m221:Float = lhs.rawData[4],
			m231:Float = lhs.rawData[8],
			m241:Float = lhs.rawData[12],
			m212:Float = lhs.rawData[1],
			m222:Float = lhs.rawData[5],
			m232:Float = lhs.rawData[9],
			m242:Float = lhs.rawData[13],
			m213:Float = lhs.rawData[2],
			m223:Float = lhs.rawData[6],
			m233:Float = lhs.rawData[10],
			m243:Float = lhs.rawData[14],
			m214:Float = lhs.rawData[3],
			m224:Float = lhs.rawData[7],
			m234:Float = lhs.rawData[11],
			m244:Float = lhs.rawData[15];

		rawData[0] = m111 * m211 + m112 * m221 + m113 * m231 + m114 * m241;
		rawData[1] = m111 * m212 + m112 * m222 + m113 * m232 + m114 * m242;
		rawData[2] = m111 * m213 + m112 * m223 + m113 * m233 + m114 * m243;
		rawData[3] = m111 * m214 + m112 * m224 + m113 * m234 + m114 * m244;

		rawData[4] = m121 * m211 + m122 * m221 + m123 * m231 + m124 * m241;
		rawData[5] = m121 * m212 + m122 * m222 + m123 * m232 + m124 * m242;
		rawData[6] = m121 * m213 + m122 * m223 + m123 * m233 + m124 * m243;
		rawData[7] = m121 * m214 + m122 * m224 + m123 * m234 + m124 * m244;

		rawData[8] = m131 * m211 + m132 * m221 + m133 * m231 + m134 * m241;
		rawData[9] = m131 * m212 + m132 * m222 + m133 * m232 + m134 * m242;
		rawData[10] = m131 * m213 + m132 * m223 + m133 * m233 + m134 * m243;
		rawData[11] = m131 * m214 + m132 * m224 + m133 * m234 + m134 * m244;

		rawData[12] = m141 * m211 + m142 * m221 + m143 * m231 + m144 * m241;
		rawData[13] = m141 * m212 + m142 * m222 + m143 * m232 + m144 * m242;
		rawData[14] = m141 * m213 + m142 * m223 + m143 * m233 + m144 * m243;
		rawData[15] = m141 * m214 + m142 * m224 + m143 * m234 + m144 * m244;
	}

	/**
		Appends an incremental rotation to a Matrix3D object. When the Matrix3D object is
		applied to a display object, the matrix performs the rotation after other
		transformations in the Matrix3D object.

		The display object's rotation is defined by an axis, an incremental degree of
		rotation around the axis, and an optional pivot point for the center of the
		object's rotation. The axis can be any general direction. The common axes are the
		`X_AXIS (Vector3D(1,0,0))`, `Y_AXIS (Vector3D(0,1,0))`, and
		`Z_AXIS (Vector3D(0,0,1))`. In aviation terminology, the rotation about the y axis
		is called yaw. The rotation about the x axis is called pitch. The rotation about
		the z axis is called roll.

		The order of transformation matters. A rotation followed by a translation
		transformation produces a different effect than a translation followed by a
		rotation transformation.

		The rotation effect is not absolute. It is relative to the current position and
		orientation. To make an absolute change to the transformation matrix, use the
		`recompose()` method. The `appendRotation()` method is also different from the
		axis rotation property of the display object, such as `rotationX` property. The
		`rotation` property is always performed before any translation, whereas the
		`appendRotation()` method is performed relative to what is already in the matrix.
		To make sure that you get a similar effect as the display object's axis rotation
		property, use the `prependRotation()` method, which performs the rotation before
		other transformations in the matrix.

		When the `appendRotation()` method's transformation is applied to a Matrix3D object
		of a display object, the cached rotation property values of the display object
		are invalidated.

		One way to have a display object rotate around a specific point relative to its
		location is to set the translation of the object to the specified point, rotate
		the object using the `appendRotation()` method, and translate the object back to
		the original position. In the following example, the myObject 3D display object
		makes a y-axis rotation around the coordinate (10,10,0).

		```haxe
		myObject.z = 1;
		myObject.transform.matrix3D.appendTranslation(10,10,0);
		myObject.transform.matrix3D.appendRotation(1, Vector3D.Y_AXIS);
		myObject.transform.matrix3D.appendTranslation(-10,-10,0);
		```

		@param	degrees	The degree of the rotation.
		@param	axis	The axis or direction of rotation. The usual axes are the
		`X_AXIS (Vector3D(1,0,0))`, `Y_AXIS (Vector3D(0,1,0))`, and
		`Z_AXIS (Vector3D(0,0,1))`. This vector should have a length of one.
		@param	pivotPoint	A point that determines the center of an object's rotation.
		The default pivot point for an object is its registration point.
	**/
	public function appendRotation(degrees:Float, axis:Vector3D, pivotPoint:Vector3D = null):Void
	{
		append(__getRotation(degrees, axis, pivotPoint));
	}

	/**
		Appends an incremental scale change along the x, y, and z axes to a Matrix3D
		object. When the Matrix3D object is applied to a display object, the matrix
		performs the scale changes after other transformations in the Matrix3D object.
		The default scale factor is (1.0, 1.0, 1.0).

		The scale is defined as a set of three incremental changes along the three axes
		(x,y,z). You can multiply each axis with a different number. When the scale
		changes are applied to a display object, the object's size increases or decreases.
		For example, setting the x, y, and z axes to two doubles the size of the object,
		while setting the axes to 0.5 halves the size. To make sure that the scale
		transformation only affects a specific axis, set the other parameters to one. A
		parameter of one means no scale change along the specific axis.

		The `appendScale()` method can be used for resizing as well as for managing
		distortions, such as stretch or contract of a display object, or for zooming in
		and out on a location. Scale transformations are automatically performed during a
		display object's rotation and translation.

		The order of transformation matters. A resizing followed by a translation
		transformation produces a different effect than a translation followed by a
		resizing transformation.

		@param	xScale	A multiplier used to scale the object along the x axis.
		@param	yScale	A multiplier used to scale the object along the y axis.
		@param	zScale	A multiplier used to scale the object along the z axis.
	**/
	public function appendScale(xScale:Float, yScale:Float, zScale:Float):Void
	{
		this.append(new Matrix3D(new Vector<Float>([
			xScale, 0.0, 0.0, 0.0, 0.0, yScale, 0.0, 0.0, 0.0, 0.0, zScale, 0.0, 0.0, 0.0, 0.0, 1.0
		])));
	}

	/**
		Appends an incremental translation, a repositioning along the x, y, and z axes,
		to a Matrix3D object. When the Matrix3D object is applied to a display object,
		the matrix performs the translation changes after other transformations in the
		Matrix3D object.

		The translation is defined as a set of three incremental changes along the
		three axes (x,y,z). When the transformation is applied to a display object, the
		display object moves from it current location along the x, y, and z axes as
		specified by the parameters. To make sure that the translation only affects a
		specific axis, set the other parameters to zero. A zero parameter means no change
		along the specific axis.

		The translation changes are not absolute. They are relative to the current
		position and orientation of the matrix. To make an absolute change to the
		transformation matrix, use the recompose() method. The order of transformation
		also matters. A translation followed by a rotation transformation produces a
		different effect than a rotation followed by a translation.

		@param	x	An incremental translation along the x axis.
		@param	y	An incremental translation along the y axis.
		@param	z	An incremental translation along the z axis.
	**/
	public function appendTranslation(x:Float, y:Float, z:Float):Void
	{
		rawData[12] += x;
		rawData[13] += y;
		rawData[14] += z;
	}

	/**
		Returns a new Matrix3D object that is an exact copy of the current Matrix3D object.

		@returns	A new Matrix3D object that is an exact copy of the current Matrix3D
		object.
	**/
	public function clone():Matrix3D
	{
		return new Matrix3D(rawData);
	}

	/**
		Copies a Vector3D object into specific column of the calling Matrix3D object.

		@param	column	The destination column of the copy.
		@param	vector3D	The Vector3D object from which to copy the data.
	**/
	public function copyColumnFrom(column:Int, vector3D:Vector3D):Void
	{
		if (vector3D == null)
		{
			throw new TypeError("Error #2007: Parameter vector3D must be non-null.", 2007);
		}

		switch (column)
		{
			case 0:
				rawData[0] = vector3D.x;
				rawData[1] = vector3D.y;
				rawData[2] = vector3D.z;
				rawData[3] = vector3D.w;

			case 1:
				rawData[4] = vector3D.x;
				rawData[5] = vector3D.y;
				rawData[6] = vector3D.z;
				rawData[7] = vector3D.w;

			case 2:
				rawData[8] = vector3D.x;
				rawData[9] = vector3D.y;
				rawData[10] = vector3D.z;
				rawData[11] = vector3D.w;

			case 3:
				rawData[12] = vector3D.x;
				rawData[13] = vector3D.y;
				rawData[14] = vector3D.z;
				rawData[15] = vector3D.w;

			default:
		}
	}

	/**
		Copies specific column of the calling Matrix3D object into the Vector3D object.

		@param	column	The column from which to copy the data.
		@param	vector3D	The destination Vector3D object of the copy.
	**/
	public function copyColumnTo(column:Int, vector3D:Vector3D):Void
	{
		if (vector3D == null)
		{
			throw new TypeError("Error #2007: Parameter vector3D must be non-null.", 2007);
		}

		switch (column)
		{
			case 0:
				vector3D.x = rawData[0];
				vector3D.y = rawData[1];
				vector3D.z = rawData[2];
				vector3D.w = rawData[3];

			case 1:
				vector3D.x = rawData[4];
				vector3D.y = rawData[5];
				vector3D.z = rawData[6];
				vector3D.w = rawData[7];

			case 2:
				vector3D.x = rawData[8];
				vector3D.y = rawData[9];
				vector3D.z = rawData[10];
				vector3D.w = rawData[11];

			case 3:
				vector3D.x = rawData[12];
				vector3D.y = rawData[13];
				vector3D.z = rawData[14];
				vector3D.w = rawData[15];

			default:
		}
	}

	/**
		Copies all of the matrix data from the source Matrix3D object into the calling
		Matrix3D object.

		@param	sourceMatrix3D	The Matrix3D object from which to copy the data.
	**/
	public function copyFrom(other:Matrix3D):Void
	{
		if (other == null)
		{
			throw new TypeError("Error #2007: Parameter source must be non-null.", 2007);
		}

		rawData = other.rawData;
	}

	/**
		Copies all of the vector data from the source vector object into the calling
		Matrix3D object. The optional `index` parameter allows you to select any starting
		slot in the vector.

		@param	vector	The vector object from which to copy the data.
		@param	index
		@param	transpose
	**/
	public function copyRawDataFrom(vector:Vector<Float>, index:UInt = 0, transpose:Bool = false):Void
	{
		if (vector == null)
		{
			throw new TypeError("Error #2007: Parameter source must be non-null.", 2007);
		}

		if (index > vector.length)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		if (transpose)
		{
			this.transpose();
		}

		// what is after the 16 numbers of a matrix is not part of it
		var length:Int = vector.length - index;
		if (length > 16) length = 16;

		for (i in 0...length)
		{
			rawData[i] = vector[i + index];
		}

		if (transpose)
		{
			this.transpose();
		}
	}

	/**
		Copies all of the matrix data from the calling Matrix3D object into the
		provided vector. The optional index parameter allows you to select any target
		starting slot in the vector.

		@param	vector	The vector object to which to copy the data.
		@param	index
		@param	transpose
	**/
	public function copyRawDataTo(vector:Vector<Float>, index:UInt = 0, transpose:Bool = false):Void
	{
		if (vector == null)
		{
			throw new TypeError("Error #2007: Parameter dest must be non-null.", 2007);
		}

		if (transpose)
		{
			this.transpose();
		}

		for (i in 0...rawData.length)
		{
			vector[i + index] = rawData[i];
		}

		if (transpose)
		{
			this.transpose();
		}
	}

	/**
		Copies a Vector3D object into specific row of the calling Matrix3D object.

		@param	row	The row from which to copy the data to.
		@param	vector3D	The Vector3D object from which to copy the data.
	**/
	public function copyRowFrom(row:UInt, vector3D:Vector3D):Void
	{
		if (vector3D == null)
		{
			throw new TypeError("Error #2007: Parameter vector3D must be non-null.", 2007);
		}

		switch (row)
		{
			case 0:
				rawData[0] = vector3D.x;
				rawData[4] = vector3D.y;
				rawData[8] = vector3D.z;
				rawData[12] = vector3D.w;

			case 1:
				rawData[1] = vector3D.x;
				rawData[5] = vector3D.y;
				rawData[9] = vector3D.z;
				rawData[13] = vector3D.w;

			case 2:
				rawData[2] = vector3D.x;
				rawData[6] = vector3D.y;
				rawData[10] = vector3D.z;
				rawData[14] = vector3D.w;

			case 3:
				rawData[3] = vector3D.x;
				rawData[7] = vector3D.y;
				rawData[11] = vector3D.z;
				rawData[15] = vector3D.w;

			default:
		}
	}

	/**
		Copies specific row of the calling Matrix3D object into the Vector3D object.

		@param	row	The row from which to copy the data from.
		@param	vector3D	The Vector3D object to copy the data into.
	**/
	public function copyRowTo(row:Int, vector3D:Vector3D):Void
	{
		if (vector3D == null)
		{
			throw new TypeError("Error #2007: Parameter vector3D must be non-null.", 2007);
		}

		switch (row)
		{
			case 0:
				vector3D.x = rawData[0];
				vector3D.y = rawData[4];
				vector3D.z = rawData[8];
				vector3D.w = rawData[12];

			case 1:
				vector3D.x = rawData[1];
				vector3D.y = rawData[5];
				vector3D.z = rawData[9];
				vector3D.w = rawData[13];

			case 2:
				vector3D.x = rawData[2];
				vector3D.y = rawData[6];
				vector3D.z = rawData[10];
				vector3D.w = rawData[14];

			case 3:
				vector3D.x = rawData[3];
				vector3D.y = rawData[7];
				vector3D.z = rawData[11];
				vector3D.w = rawData[15];

			default:
		}
	}

	/**
		@param	other
	**/
	public function copyToMatrix3D(other:Matrix3D):Void
	{
		if (other == null)
		{
			throw new TypeError("Error #2007: Parameter dest must be non-null.", 2007);
		}

		other.rawData = rawData;
	}

	@SuppressWarnings("checkstyle:FieldDocComment")
	@:dox(hide) @:noCompletion public static function create2D(x:Float, y:Float, scale:Float = 1, rotation:Float = 0):Matrix3D
	{
		var theta = rotation * Math.PI / 180.0;
		var c = Math.cos(theta);
		var s = Math.sin(theta);

		return new Matrix3D(new Vector<Float>([c * scale, -s * scale, 0, 0, s * scale, c * scale, 0, 0, 0, 0, 1, 0, x, y, 0, 1]));
	}

	@SuppressWarnings("checkstyle:FieldDocComment")
	@:dox(hide) @:noCompletion public static function createABCD(a:Float, b:Float, c:Float, d:Float, tx:Float, ty:Float):Matrix3D
	{
		return new Matrix3D(new Vector<Float>([a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, tx, ty, 0, 1]));
	}

	@SuppressWarnings("checkstyle:FieldDocComment")
	@:dox(hide) @:noCompletion public static function createOrtho(x0:Float, x1:Float, y0:Float, y1:Float, zNear:Float, zFar:Float):Matrix3D
	{
		var sx = 1.0 / (x1 - x0);
		var sy = 1.0 / (y1 - y0);
		var sz = 1.0 / (zFar - zNear);

		return new Matrix3D(new Vector<Float>([
			2.0 * sx,
			0,
			0,
			0,
			0,
			2.0 * sy,
			0,
			0,
			0,
			0,
			-2.0 * sz,
			0,
			-(x0 + x1) * sx,
			-(y0 + y1) * sy,
			-(zNear + zFar) * sz,
			1
		]));
	}

	/**
		Returns the transformation matrix's translation, rotation, and scale settings as
		a Vector of three Vector3D objects. The first Vector3D object holds the
		translation elements. The second Vector3D object holds the rotation elements.
		The third Vector3D object holds the scale elements.

		Some Matrix3D methods, such as the `interpolateTo()` method, automatically
		decompose and recompose the matrix to perform their transformation.

		To modify the matrix's transformation with an absolute parent frame of reference,
		retrieve the settings with the `decompose()` method and make the appropriate
		changes. You can then set the Matrix3D object to the modified transformation
		using the `recompose()` method.

		The `decompose()` method's parameter specifies the orientation style that is
		meant to be used for the transformation. The default orientation is `eulerAngles`,
		which defines the orientation with three separate angles of rotation for each
		axis. The rotations occur consecutively and do not change the axis of each other.
		The display object's axis rotation properties perform Euler Angles orientation
		style transformation. The other orientation style options are `axisAngle` and
		`quaternion`. The Axis Angle orientation uses a combination of an axis and an
		angle to determine the orientation. The axis around which the object is rotated
		is a unit vector that represents a direction. The angle represents the magnitude
		of the rotation about the vector. The direction also determines where a display
		object is facing and the angle determines which way is up. The `appendRotation()`
		and `prependRotation()` methods use the Axis Angle orientation. The `quaternion`
		orientation uses complex numbers and the fourth element of a vector. The three
		axes of rotation (x,y,z) and an angle of rotation (w) represent the orientation.
		The `interpolate()` method uses quaternion.

		@param	orientationStyle	An optional parameter that determines the orientation
		style used for the matrix transformation. The three types of orientation style
		are `eulerAngles` (constant `EULER_ANGLES`), `axisAngle` (constant `AXIS_ANGLE`),
		and `quaternion` (constant `QUATERNION`). For additional information on the
		different orientation style, see the geom.Orientation3D class.
		@returns	A Vector of three Vector3D objects, each holding the translation,
		rotation, and scale settings, respectively.
	**/
	public function decompose(orientationStyle:Orientation3D = EULER_ANGLES):Vector<Vector3D>
	{
		var vec = new Vector<Vector3D>();
		var pos = new Vector3D();
		var rot = new Vector3D();
		var scale = new Vector3D();
		__decompose(orientationStyle, pos, rot, scale);

		vec.push(pos);
		vec.push(rot);
		vec.push(scale);

		return vec;
	}

	/**
		Returns the transformation matrix's translation, rotation, and scale settings as
		a Vector of three Vector3D objects. The first Vector3D object holds the
		translation elements. The second Vector3D object holds the rotation elements.
		The third Vector3D object holds the scale elements.

		Some Matrix3D methods, such as the `interpolateTo()` method, automatically
		decompose and recompose the matrix to perform their transformation.

		To modify the matrix's transformation with an absolute parent frame of reference,
		retrieve the settings with the `decompose()` method and make the appropriate
		changes. You can then set the Matrix3D object to the modified transformation
		using the `recompose()` method.

		The `decompose()` method's parameter specifies the orientation style that is
		meant to be used for the transformation. The default orientation is `eulerAngles`,
		which defines the orientation with three separate angles of rotation for each
		axis. The rotations occur consecutively and do not change the axis of each other.
		The display object's axis rotation properties perform Euler Angles orientation
		style transformation. The other orientation style options are `axisAngle` and
		`quaternion`. The Axis Angle orientation uses a combination of an axis and an
		angle to determine the orientation. The axis around which the object is rotated
		is a unit vector that represents a direction. The angle represents the magnitude
		of the rotation about the vector. The direction also determines where a display
		object is facing and the angle determines which way is up. The `appendRotation()`
		and `prependRotation()` methods use the Axis Angle orientation. The `quaternion`
		orientation uses complex numbers and the fourth element of a vector. The three
		axes of rotation (x,y,z) and an angle of rotation (w) represent the orientation.
		The `interpolate()` method uses quaternion.

		@param	orientationStyle	An optional parameter that determines the orientation
		style used for the matrix transformation. The three types of orientation style
		are `eulerAngles` (constant `EULER_ANGLES`), `axisAngle` (constant `AXIS_ANGLE`),
		and `quaternion` (constant `QUATERNION`). For additional information on the
		different orientation style, see the geom.Orientation3D class.
		@param output An optional vector of three Vector3D objects to be used and returned to avoid the runtime creating new objects.
		@returns	A Vector of three Vector3D objects, each holding the translation,
		rotation, and scale settings, respectively.
	**/
	public function decomposeToOutput(orientationStyle:Orientation3D = EULER_ANGLES, ?output:Vector<Vector3D>):Vector<Vector3D>
	{
		if (output == null)
		{
			output = new Vector<Vector3D>();
		}

		var parts:Array<Vector3D> = [];

		for (i in 0...3)
		{
			// read only inside the Vector, which throws past its end with openfl_vector_range_errors
			var part = i < output.length ? output[i] : null;

			if (part == null)
			{
				part = new Vector3D();
				// A fixed Vector that is too short keeps what it has room for
				output[i] = part;
			}

			parts.push(part);
		}

		__decompose(orientationStyle, parts[0], parts[1], parts[2]);

		return output;
	}

	/**
		Uses the transformation matrix without its translation elements to transform a
		Vector3D object from one space coordinate to another. The returned Vector3D
		object holds the new coordinates after the rotation and scaling transformations
		have been applied. If the `deltaTransformVector()` method applies a matrix that
		only contains a translation transformation, the returned Vector3D is the same as
		the original Vector3D object.

		You can use the `deltaTransformVector()` method to have a display object in one
		coordinate space respond to the rotation transformation of a second display
		object. The object does not copy the rotation; it only changes its position to
		reflect the changes in the rotation. For example, to use the display.Graphics
		API for drawing a rotating 3D display object, you must map the object's rotating
		coordinates to a 2D point. First, retrieve the object's 3D coordinates after each
		rotation, using the `deltaTransformVector()` method. Next, apply the display
		object's `local3DToGlobal()` method to translate the 3D coordinates to 2D points.
		You can then use the 2D points to draw the rotating 3D object.

		**Note:** This method automatically sets the `w` component of the passed Vector3D
		to 0.0.

		@param	v	A Vector3D object holding the coordinates that are going to be
		transformed.
		@returns	Vector3D	A Vector3D object with the transformed coordinates.
	**/
	public function deltaTransformVector(v:Vector3D):Vector3D
	{
		if (v == null)
		{
			throw new TypeError("Error #2007: Parameter vector must be non-null.", 2007);
		}

		var x:Float = v.x, y:Float = v.y, z:Float = v.z;

		return new Vector3D((x * rawData[0] + y * rawData[4] + z * rawData[8]), (x * rawData[1] + y * rawData[5] + z * rawData[9]),
			(x * rawData[2] + y * rawData[6] + z * rawData[10]), (x * rawData[3] + y * rawData[7] + z * rawData[11]));
	}

	/**
		Uses the transformation matrix without its translation elements to transform a
		Vector3D object from one space coordinate to another. The returned Vector3D
		object holds the new coordinates after the rotation and scaling transformations
		have been applied. If the `deltaTransformVector()` method applies a matrix that
		only contains a translation transformation, the returned Vector3D is the same as
		the original Vector3D object.

		You can use the `deltaTransformVector()` method to have a display object in one
		coordinate space respond to the rotation transformation of a second display
		object. The object does not copy the rotation; it only changes its position to
		reflect the changes in the rotation. For example, to use the display.Graphics
		API for drawing a rotating 3D display object, you must map the object's rotating
		coordinates to a 2D point. First, retrieve the object's 3D coordinates after each
		rotation, using the `deltaTransformVector()` method. Next, apply the display
		object's `local3DToGlobal()` method to translate the 3D coordinates to 2D points.
		You can then use the 2D points to draw the rotating 3D object.

		**Note:** This method automatically sets the `w` component of the passed Vector3D
		to 0.0.

		@param	v	A Vector3D object holding the coordinates that are going to be
		transformed.
		@param output An optional Vector3D object to be used and returned to avoid the runtime creating a new object.
		@returns	Vector3D	A Vector3D object with the transformed coordinates.
	**/
	public function deltaTransformVectorToOutput(v:Vector3D, output:Vector3D):Vector3D
	{
		var x:Float = v.x, y:Float = v.y, z:Float = v.z;

		if (output != null)
		{
			output.setTo((x * rawData[0] + y * rawData[4] + z * rawData[8]), (x * rawData[1] + y * rawData[5] + z * rawData[9]),
				(x * rawData[2] + y * rawData[6] + z * rawData[10]));
			output.w = (x * rawData[3] + y * rawData[7] + z * rawData[11]);
			return output;
		}
		return new Vector3D((x * rawData[0] + y * rawData[4] + z * rawData[8]), (x * rawData[1] + y * rawData[5] + z * rawData[9]),
			(x * rawData[2] + y * rawData[6] + z * rawData[10]), (x * rawData[3] + y * rawData[7] + z * rawData[11]));
	}

	/**
		Converts the current matrix to an identity or unit matrix. An identity matrix has
		a value of one for the elements on the main diagonal and a value of zero for all
		other elements. The result is a matrix where the rawData value is
		1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1 and the rotation setting is set to
		`Vector3D(0,0,0)`, the position or translation setting is set to `Vector3D(0,0,0)`,
		and the scale is set to `Vector3D(1,1,1)`. Here is a representation of an
		identity matrix.

		![Identity Matrix](/images/identityMatrix.jpg)

		An object transformed by applying an identity matrix performs no transformation.
		In other words, if a matrix is multiplied by an identity matrix, the result is a
		matrix that is the same as (identical to) the original matrix.
	**/
	public function identity():Void
	{
		rawData = new Vector<Float>([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0]);
	}

	/**
		Interpolates the translation, rotation, and scale transformation of one matrix
		toward those of the target matrix.

		The `interpolate()` method avoids some of the unwanted results that can occur
		when using methods such as the display object's axis rotation properties. The
		`interpolate()` method invalidates the cached value of the rotation property of
		the display object and converts the orientation elements of the display object's
		matrix to a quaternion before interpolation. This method guarantees the shortest,
		most efficient path for the rotation. It also produces a smooth, gimbal-lock-free
		rotation. A gimbal lock can occur when using Euler Angles, where each axis is
		handled independently. During the rotation around two or more axes, the axes can
		become aligned, leading to unexpected results. Quaternion rotation avoids the
		gimbal lock.

		Consecutive calls to the `interpolate()` method can produce the effect of a
		display object starting quickly and then slowly approaching another display
		object. For example, if you set the `thisMat` parameter to the returned Matrix3D
		object, the `toMat` parameter to the target display object's associated Matrix3D
		object, and the `percent` parameter to 0.1, the display object moves ten percent
		toward the target object. On subsequent calls or in subsequent frames, the object
		moves ten percent of the remaining 90 percent, then ten percent of the remaining
		distance, and continues until it reaches the target.

		@param	thisMat	The Matrix3D object that is to be interpolated.
		@param	toMat	The target Matrix3D object.
		@param	percent	A value between 0 and 1 that determines the percent the
		`thisMat` Matrix3D object is interpolated toward the target Matrix3D object.
		A value outside that range is taken as the nearer end.
		@returns	A Matrix3D object with elements that place the values of the matrix
		between the original matrix and the target matrix. When the returned matrix is
		applied to the this display object, the object moves the specified percent closer
		to the target object. It has no scale: like `interpolateTo()`, this method only
		turns and moves.
		@throws	TypeError	`thisMat` or `toMat` is `null`.
	**/
	public static function interpolate(thisMat:Matrix3D, toMat:Matrix3D, percent:Float):Matrix3D
	{
		return interpolateToOutput(thisMat, toMat, percent, null);
	}

	/**
		Interpolates the translation, rotation, and scale transformation of one matrix
		toward those of the target matrix.

		The `interpolate()` method avoids some of the unwanted results that can occur
		when using methods such as the display object's axis rotation properties. The
		`interpolate()` method invalidates the cached value of the rotation property of
		the display object and converts the orientation elements of the display object's
		matrix to a quaternion before interpolation. This method guarantees the shortest,
		most efficient path for the rotation. It also produces a smooth, gimbal-lock-free
		rotation. A gimbal lock can occur when using Euler Angles, where each axis is
		handled independently. During the rotation around two or more axes, the axes can
		become aligned, leading to unexpected results. Quaternion rotation avoids the
		gimbal lock.

		Consecutive calls to the `interpolate()` method can produce the effect of a
		display object starting quickly and then slowly approaching another display
		object. For example, if you set the `thisMat` parameter to the returned Matrix3D
		object, the `toMat` parameter to the target display object's associated Matrix3D
		object, and the `percent` parameter to 0.1, the display object moves ten percent
		toward the target object. On subsequent calls or in subsequent frames, the object
		moves ten percent of the remaining 90 percent, then ten percent of the remaining
		distance, and continues until it reaches the target.

		@param	thisMat	The Matrix3D object that is to be interpolated.
		@param	toMat	The target Matrix3D object.
		@param	percent	A value between 0 and 1 that determines the percent the
		`thisMat` Matrix3D object is interpolated toward the target Matrix3D object.
		A value outside that range is taken as the nearer end.
		@param output An optional Matrix3D object to be used and returned to avoid the runtime creating a new object.
		@returns	A Matrix3D object with elements that place the values of the matrix
		between the original matrix and the target matrix. When the returned matrix is
		applied to the this display object, the object moves the specified percent closer
		to the target object. It has no scale: like `interpolateTo()`, this method only
		turns and moves.
		@throws	TypeError	`thisMat` or `toMat` is `null`.
	**/
	public static function interpolateToOutput(thisMat:Matrix3D, toMat:Matrix3D, percent:Float, output:Matrix3D):Matrix3D
	{
		if (thisMat == null)
		{
			throw new TypeError("Error #2007: Parameter fromMat must be non-null.", 2007);
		}

		if (toMat == null)
		{
			throw new TypeError("Error #2007: Parameter toMat must be non-null.", 2007);
		}

		if (output == null)
		{
			output = new Matrix3D();
		}

		percent = percent < 0 ? 0 : (percent > 1 ? 1 : percent);

		var from = thisMat.rawData;
		var to = toMat.rawData;
		var position = new Vector3D();
		position.x = from[12] + (to[12] - from[12]) * percent;
		position.y = from[13] + (to[13] - from[13]) * percent;
		position.z = from[14] + (to[14] - from[14]) * percent;

		output.__setInterpolated(thisMat.__getInterpolationQuaternion(), toMat.__getInterpolationQuaternion(), percent, position);

		return output;
	}

	/**
		Interpolates this matrix towards the translation, rotation, and scale
		transformations of the target matrix.

		The `interpolateTo()` method avoids the unwanted results that can occur when
		using methods such as the display object's axis rotation properties. The
		`interpolateTo()` method invalidates the cached value of the rotation property of
		the display object and converts the orientation elements of the display object's
		matrix to a quaternion before interpolation. This method guarantees the shortest,
		most efficient path for the rotation. It also produces a smooth, gimbal-lock-free
		rotation. A gimbal lock can occur when using Euler Angles, where each axis is
		handled independently. During the rotation around two or more axes, the axes can
		become aligned, leading to unexpected results. Quaternion rotation avoids the
		gimbal lock.

		**Note:** In case of interpolation, the scaling value of the matrix will reset and
		the matrix will be normalized.

		Consecutive calls to the `interpolateTo()` method can produce the effect of a
		display object starting quickly and then slowly approaching another display
		object. For example, if the percent parameter is set to 0.1, the display object
		moves ten percent toward the target object specified by the `toMat` parameter.
		On subsequent calls or in subsequent frames, the object moves ten percent of the
		remaining 90 percent, then ten percent of the remaining distance, and continues
		until it reaches the target.

		@param	toMat	The target Matrix3D object.
		@param	percent	A value between 0 and 1 that determines the location of the
		display object relative to the target. At 0 the display object stays at its
		current position, and at 1 it is at the target's. A value outside that range is
		taken as the nearer end.
		@throws	TypeError	`toMat` is `null`.
	**/
	public function interpolateTo(toMat:Matrix3D, percent:Float):Void
	{
		interpolateToOutput(this, toMat, percent, this);
	}

	/**
		Inverts the current matrix. An inverted matrix is the same size as the original
		but performs the opposite transformation of the original matrix. For example, if
		the original matrix has an object rotate around the x axis in one direction, the
		inverse of the matrix will have the object rotate around the axis in the opposite
		direction. Applying an inverted matrix to an object undoes the transformation
		performed by the original matrix. If a matrix is multiplied by its inverse
		matrix, the result is an identity matrix.

		An inverse of a matrix can be used to divide one matrix by another. The way to
		divide matrix A by matrix B is to multiply matrix A by the inverse of matrix B.
		The inverse matrix can also be used with a camera space. When the camera moves in
		the world space, the object in the world needs to move in the opposite direction
		to transform from the world view to the camera or view space. For example, if the
		camera moves closer, the objects becomes bigger. In other words, if the camera
		moves down the world z axis, the object moves up world z axis.

		The `invert()` method replaces the current matrix with an inverted matrix. If you
		want to invert a matrix without altering the current matrix, first copy the
		current matrix by using the clone() method and then apply the `invert()` method
		to the copy.

		The Matrix3D object must be invertible.

		@returns	Returns `true` if the matrix was successfully inverted.
	**/
	public function invert():Bool
	{
		var d = determinant;
		var invertable = d != 0;

		if (invertable)
		{
			d = 1 / d;

			var m11:Float = rawData[0];
			var m21:Float = rawData[4];
			var m31:Float = rawData[8];
			var m41:Float = rawData[12];
			var m12:Float = rawData[1];
			var m22:Float = rawData[5];
			var m32:Float = rawData[9];
			var m42:Float = rawData[13];
			var m13:Float = rawData[2];
			var m23:Float = rawData[6];
			var m33:Float = rawData[10];
			var m43:Float = rawData[14];
			var m14:Float = rawData[3];
			var m24:Float = rawData[7];
			var m34:Float = rawData[11];
			var m44:Float = rawData[15];

			rawData[0] = d * (m22 * (m33 * m44 - m43 * m34) - m32 * (m23 * m44 - m43 * m24) + m42 * (m23 * m34 - m33 * m24));
			rawData[1] = -d * (m12 * (m33 * m44 - m43 * m34) - m32 * (m13 * m44 - m43 * m14) + m42 * (m13 * m34 - m33 * m14));
			rawData[2] = d * (m12 * (m23 * m44 - m43 * m24) - m22 * (m13 * m44 - m43 * m14) + m42 * (m13 * m24 - m23 * m14));
			rawData[3] = -d * (m12 * (m23 * m34 - m33 * m24) - m22 * (m13 * m34 - m33 * m14) + m32 * (m13 * m24 - m23 * m14));
			rawData[4] = -d * (m21 * (m33 * m44 - m43 * m34) - m31 * (m23 * m44 - m43 * m24) + m41 * (m23 * m34 - m33 * m24));
			rawData[5] = d * (m11 * (m33 * m44 - m43 * m34) - m31 * (m13 * m44 - m43 * m14) + m41 * (m13 * m34 - m33 * m14));
			rawData[6] = -d * (m11 * (m23 * m44 - m43 * m24) - m21 * (m13 * m44 - m43 * m14) + m41 * (m13 * m24 - m23 * m14));
			rawData[7] = d * (m11 * (m23 * m34 - m33 * m24) - m21 * (m13 * m34 - m33 * m14) + m31 * (m13 * m24 - m23 * m14));
			rawData[8] = d * (m21 * (m32 * m44 - m42 * m34) - m31 * (m22 * m44 - m42 * m24) + m41 * (m22 * m34 - m32 * m24));
			rawData[9] = -d * (m11 * (m32 * m44 - m42 * m34) - m31 * (m12 * m44 - m42 * m14) + m41 * (m12 * m34 - m32 * m14));
			rawData[10] = d * (m11 * (m22 * m44 - m42 * m24) - m21 * (m12 * m44 - m42 * m14) + m41 * (m12 * m24 - m22 * m14));
			rawData[11] = -d * (m11 * (m22 * m34 - m32 * m24) - m21 * (m12 * m34 - m32 * m14) + m31 * (m12 * m24 - m22 * m14));
			rawData[12] = -d * (m21 * (m32 * m43 - m42 * m33) - m31 * (m22 * m43 - m42 * m23) + m41 * (m22 * m33 - m32 * m23));
			rawData[13] = d * (m11 * (m32 * m43 - m42 * m33) - m31 * (m12 * m43 - m42 * m13) + m41 * (m12 * m33 - m32 * m13));
			rawData[14] = -d * (m11 * (m22 * m43 - m42 * m23) - m21 * (m12 * m43 - m42 * m13) + m41 * (m12 * m23 - m22 * m13));
			rawData[15] = d * (m11 * (m22 * m33 - m32 * m23) - m21 * (m12 * m33 - m32 * m13) + m31 * (m12 * m23 - m22 * m13));
		}

		return invertable;
	}

	/**
		Rotates the display object so that it faces a specified position. This method
		allows for an in-place modification to the orientation. The forward direction
		vector of the display object (the at Vector3D object) points at the specified
		world-relative position. The display object's up direction is specified with the
		up Vector3D object.

		The `pointAt()` method invalidates the cached rotation property value of the
		display object. The method decomposes the display object's matrix and modifies the
		rotation elements to have the object turn to the specified position. It then
		recomposes (updates) the display object's matrix, which performs the
		transformation. If the object is pointing at a moving target, such as a moving
		object's position, then with each subsequent call, the method has the object
		rotate toward the moving target.

		**Note:** If you use the `Matrix3D.pointAt()` method without setting the
		optional parameters, a target object does not face the specified world-relative
		position by default. You need to set the values for at to the -y-axis (0,-1,0)
		and up to the -z axis (0,0,-1).

		@param	pos	The world-relative position of the target object. World-relative
		defines the object's transformation relative to the world space and coordinates,
		where all objects are positioned.
		@param	at	The object-relative vector that defines where the display object is
		pointing. Object-relative defines the object's transformation relative to the
		object space, the object's own frame of reference and coordinate system. Default
		value is the +y axis (0,1,0).
		@param	up	The object-relative vector that defines "up" for the display object.
		If the object is drawn looking down from above, the +z axis is its "up" vector.
		Object-relative defines the object's transformation relative to the object space,
		the object's own frame of reference and coordinate system. Default value is the
		+z-axis (0,0,1).
	**/
	public function pointAt(pos:Vector3D, at:Vector3D = null, up:Vector3D = null):Void
	{
		if (pos == null)
		{
			throw new TypeError("Error #2007: Parameter position must be non-null.", 2007);
		}

		var frame = __getPointAtFrame(pos, at, up);
		if (frame == null) return;

		var position = new Vector3D();
		var rotation = new Vector3D();
		var scale = new Vector3D();
		__decompose(Orientation3D.EULER_ANGLES, position, rotation, scale);

		// As AIR 32 gives it: the scales go along the turned frame as forward (the at axis) z, up y and
		// the third x
		__setPointAtFrame(frame, scale.z, scale.y, scale.x);
	}

	/**
		Prepends a matrix by multiplying the current Matrix3D object by another Matrix3D
		object. The result combines both matrix transformations.

		Matrix multiplication is different from matrix addition. Matrix multiplication is
		not commutative. In other words, A times B is not equal to B times A. With the
		`prepend()` method, the multiplication happens from the right side, meaning the `rhs`
		Matrix3D object is on the right side of the multiplication operator.

		```haxe
		thisMatrix = thisMatrix * rhs
		```

		The modifications made by `prepend()` method are object-space-relative. In other
		words, they are always relative to the object's initial frame of reference.

		The `prepend()` method replaces the current matrix with the prepended matrix. If
		you want to prepend two matrixes without altering the current matrix, first copy
		the current matrix by using the `clone()` method and then apply the `prepend()`
		method to the copy.

		@param	rhs	A right-hand-side of the matrix by which the current Matrix3D is
		multiplied.
	**/
	public function prepend(rhs:Matrix3D):Void
	{
		if (rhs == null)
		{
			throw new TypeError("Error #2007: Parameter rhs must be non-null.", 2007);
		}

		var m111:Float = rhs.rawData[0],
			m121:Float = rhs.rawData[4],
			m131:Float = rhs.rawData[8],
			m141:Float = rhs.rawData[12],
			m112:Float = rhs.rawData[1],
			m122:Float = rhs.rawData[5],
			m132:Float = rhs.rawData[9],
			m142:Float = rhs.rawData[13],
			m113:Float = rhs.rawData[2],
			m123:Float = rhs.rawData[6],
			m133:Float = rhs.rawData[10],
			m143:Float = rhs.rawData[14],
			m114:Float = rhs.rawData[3],
			m124:Float = rhs.rawData[7],
			m134:Float = rhs.rawData[11],
			m144:Float = rhs.rawData[15],
			m211:Float = this.rawData[0],
			m221:Float = this.rawData[4],
			m231:Float = this.rawData[8],
			m241:Float = this.rawData[12],
			m212:Float = this.rawData[1],
			m222:Float = this.rawData[5],
			m232:Float = this.rawData[9],
			m242:Float = this.rawData[13],
			m213:Float = this.rawData[2],
			m223:Float = this.rawData[6],
			m233:Float = this.rawData[10],
			m243:Float = this.rawData[14],
			m214:Float = this.rawData[3],
			m224:Float = this.rawData[7],
			m234:Float = this.rawData[11],
			m244:Float = this.rawData[15];

		rawData[0] = m111 * m211 + m112 * m221 + m113 * m231 + m114 * m241;
		rawData[1] = m111 * m212 + m112 * m222 + m113 * m232 + m114 * m242;
		rawData[2] = m111 * m213 + m112 * m223 + m113 * m233 + m114 * m243;
		rawData[3] = m111 * m214 + m112 * m224 + m113 * m234 + m114 * m244;

		rawData[4] = m121 * m211 + m122 * m221 + m123 * m231 + m124 * m241;
		rawData[5] = m121 * m212 + m122 * m222 + m123 * m232 + m124 * m242;
		rawData[6] = m121 * m213 + m122 * m223 + m123 * m233 + m124 * m243;
		rawData[7] = m121 * m214 + m122 * m224 + m123 * m234 + m124 * m244;

		rawData[8] = m131 * m211 + m132 * m221 + m133 * m231 + m134 * m241;
		rawData[9] = m131 * m212 + m132 * m222 + m133 * m232 + m134 * m242;
		rawData[10] = m131 * m213 + m132 * m223 + m133 * m233 + m134 * m243;
		rawData[11] = m131 * m214 + m132 * m224 + m133 * m234 + m134 * m244;

		rawData[12] = m141 * m211 + m142 * m221 + m143 * m231 + m144 * m241;
		rawData[13] = m141 * m212 + m142 * m222 + m143 * m232 + m144 * m242;
		rawData[14] = m141 * m213 + m142 * m223 + m143 * m233 + m144 * m243;
		rawData[15] = m141 * m214 + m142 * m224 + m143 * m234 + m144 * m244;
	}

	/**
		Prepends an incremental rotation to a Matrix3D object. When the Matrix3D object is
		applied to a display object, the matrix performs the rotation before other
		transformations in the Matrix3D object.

		The display object's rotation is defined by an axis, an incremental degree of
		rotation around the axis, and an optional pivot point for the center of the
		object's rotation. The axis can be any general direction. The common axes are the
		`X_AXIS (Vector3D(1,0,0))`, `Y_AXIS (Vector3D(0,1,0))`, and
		`Z_AXIS (Vector3D(0,0,1))`. In aviation terminology, the rotation about the y
		axis is called yaw. The rotation about the x axis is called pitch. The rotation
		about the z axis is called roll.

		The order of transformation matters. A rotation followed by a translation
		transformation produces a different effect than a translation followed by a
		rotation.

		The rotation effect is not absolute. The effect is object-relative, relative to
		the frame of reference of the original position and orientation. To make an
		absolute change to the transformation, use the `recompose()` method.

		When the `prependRotation()` method's transformation is applied to a Matrix3D
		object of a display object, the cached rotation property values of the display
		object are invalidated.

		One way to have a display object rotate around a specific point relative to its
		location is to set the translation of the object to the specified point, rotate
		the object using the `prependRotation()` method, and translate the object back to
		the original position. In the following example, the `myObject` 3D display object
		makes a y-axis rotation around the coordinate (10,10,0).

		```haxe
		myObject.z = 1;
		myObject.transform.matrix3D.prependTranslation(10,10,0);
		myObject.transform.matrix3D.prependRotation(1, Vector3D.Y_AXIS);
		myObject.transform.matrix3D.prependTranslation(-10,-10,0);
		```

		@param	degrees	The degree of rotation.
		@param	axis	The axis or direction of rotation. The usual axes are the
		`X_AXIS (Vector3D(1,0,0))`, `Y_AXIS (Vector3D(0,1,0))`, and
		`Z_AXIS (Vector3D(0,0,1))`. This vector should have a length of one.
		@param	pivotPoint	A point that determines the center of rotation. The default
		pivot point for an object is its registration point.
	**/
	public function prependRotation(degrees:Float, axis:Vector3D, pivotPoint:Vector3D = null):Void
	{
		prepend(__getRotation(degrees, axis, pivotPoint));
	}

	/**
		Prepends an incremental scale change along the x, y, and z axes to a Matrix3D
		object. When the Matrix3D object is applied to a display object, the matrix
		performs the scale changes before other transformations in the Matrix3D
		object. The changes are object-relative, relative to the frame of reference of
		the original position and orientation. The default scale factor is (1.0, 1.0, 1.0).

		The scale is defined as a set of three incremental changes along the three
		axes (x,y,z). You can multiply each axis with a different number. When the
		scale changes are applied to a display object, the object's size increases or
		decreases. For example, setting the x, y, and z axes to two doubles the size of
		the object, while setting the axes to 0.5 halves the size. To make sure that the
		scale transformation only affects a specific axis, set the other parameters to
		one. A parameter of one means no scale change along the specific axis.

		The `prependScale()` method can be used for resizing as well as for managing
		distortions, such as stretch or contract of a display object. It can also be used
		for zooming in and out on a location. Scale transformations are automatically
		performed during a display object's rotation and translation.

		The order of transformation matters. A resizing followed by a translation
		transformation produces a different effect than a translation followed by a
		resizing transformation.

		@param	xScale	A multiplier used to scale the object along the x axis.
		@param	yScale	A multiplier used to scale the object along the y axis.
		@param	zScale	A multiplier used to scale the object along the z axis.
	**/
	public function prependScale(xScale:Float, yScale:Float, zScale:Float):Void
	{
		this.prepend(new Matrix3D(new Vector<Float>([
			xScale, 0.0, 0.0, 0.0, 0.0, yScale, 0.0, 0.0, 0.0, 0.0, zScale, 0.0, 0.0, 0.0, 0.0, 1.0
		])));
	}

	/**
		Prepends an incremental translation, a repositioning along the x, y, and z axes,
		to a Matrix3D object. When the Matrix3D object is applied to a display object,
		the matrix performs the translation changes before other transformations in the
		Matrix3D object.

		Translation specifies the distance the display object moves from its current
		location along the x, y, and z axes. The `prependTranslation()` method sets the
		translation as a set of three incremental changes along the three axes (x,y,z).
		To have a translation change only a specific axis, set the other parameters to
		zero. A zero parameter means no change along the specific axis.

		The translation changes are not absolute. The effect is object-relative,
		relative to the frame of reference of the original position and orientation.
		To make an absolute change to the transformation matrix, use the `recompose()`
		method. The order of transformation also matters. A translation followed by a
		rotation transformation produces a different effect than a rotation followed by
		a translation transformation. When prependTranslation() is used, the display
		object continues to move in the direction it is facing, regardless of the other
		transformations. For example, if a display object was facing toward a positive x
		axis, it continues to move in the direction specified by the
		`prependTranslation()` method, regardless of how the object has been rotated. To
		make translation changes occur after other transformations, use the
		`appendTranslation()` method.

		@param	x	An incremental translation along the x axis.
		@param	y	An incremental translation along the y axis.
		@param	z	An incremental translation along the z axis.
	**/
	public function prependTranslation(x:Float, y:Float, z:Float):Void
	{
		// prepending a translation only changes the last column
		rawData[12] += rawData[0] * x + rawData[4] * y + rawData[8] * z;
		rawData[13] += rawData[1] * x + rawData[5] * y + rawData[9] * z;
		rawData[14] += rawData[2] * x + rawData[6] * y + rawData[10] * z;
		rawData[15] += rawData[3] * x + rawData[7] * y + rawData[11] * z;
	}

	/**
		Sets the transformation matrix's translation, rotation, and scale settings. Unlike
		the incremental changes made by the display object's rotation properties or
		Matrix3D object's rotation methods, the changes made by `recompose()` method are
		absolute changes. The `recompose()` method overwrites the matrix's transformation.

		To modify the matrix's transformation with an absolute parent frame of reference,
		retrieve the settings with the decompose() method and make the appropriate
		changes. You can then set the Matrix3D object to the modified transformation
		using the `recompose()` method.

		The `recompose()` method's parameter specifies the orientation style that was
		used for the transformation. The default orientation is eulerAngles, which defines
		the orientation with three separate angles of rotation for each axis. The
		rotations occur consecutively and do not change the axis of each other. The
		display object's axis rotation properties perform Euler Angles orientation style
		transformation. The other orientation style options are axisAngle and quaternion.
		The Axis Angle orientation uses the combination of an axis and an angle to
		determine the orientation. The axis around which the object is rotated is a unit
		vector that represents a direction. The angle represents the magnitude of the
		rotation about the vector. The direction also determines where a display object
		is facing and the angle determines which way is up. The `appendRotation()` and
		`prependRotation()` methods use the Axis Angle orientation. The quaternion
		orientation uses complex numbers and the fourth element of a vector. An
		orientation is represented by the three axes of rotation (x,y,z) and an angle of
		rotation (w). The interpolate() method uses quaternion.

		@param	components	A Vector of three Vector3D objects that replace the Matrix3D
		object's translation, rotation, and scale elements.
		@param	orientationStyle	An optional parameter that determines the orientation
		style used for the matrix transformation. The three types of orientation styles
		are eulerAngles (constant `EULER_ANGLES`), axisAngle (constant `AXIS_ANGLE`), and
		quaternion (constant `QUATERNION`). For additional information on the different
		orientation style, see the geom.Orientation3D class.
		@returns	Returns `false` if any of the Vector3D elements of the components
		Vector do not exist or are `null`.
	**/
	public function recompose(components:Vector<Vector3D>, orientationStyle:Orientation3D = EULER_ANGLES):Bool
	{
		if (components == null)
		{
			throw new TypeError("Error #2007: Parameter components must be non-null.", 2007);
		}

		if (components.length < 3 || components[0] == null || components[1] == null || components[2] == null)
		{
			return false;
		}

		identity();

		var scale:Array<Float> = [];
		scale[0] = scale[1] = scale[2] = components[2].x;
		scale[4] = scale[5] = scale[6] = components[2].y;
		scale[8] = scale[9] = scale[10] = components[2].z;

		switch (orientationStyle)
		{
			case Orientation3D.EULER_ANGLES:
				var cx = Math.cos(components[1].x);
				var cy = Math.cos(components[1].y);
				var cz = Math.cos(components[1].z);
				var sx = Math.sin(components[1].x);
				var sy = Math.sin(components[1].y);
				var sz = Math.sin(components[1].z);

				rawData[0] = cy * cz * scale[0];
				rawData[1] = cy * sz * scale[1];
				rawData[2] = -sy * scale[2];
				rawData[3] = 0;
				rawData[4] = (sx * sy * cz - cx * sz) * scale[4];
				rawData[5] = (sx * sy * sz + cx * cz) * scale[5];
				rawData[6] = sx * cy * scale[6];
				rawData[7] = 0;
				rawData[8] = (cx * sy * cz + sx * sz) * scale[8];
				rawData[9] = (cx * sy * sz - sx * cz) * scale[9];
				rawData[10] = cx * cy * scale[10];
				rawData[11] = 0;
				rawData[12] = components[0].x;
				rawData[13] = components[0].y;
				rawData[14] = components[0].z;
				rawData[15] = 1;

			default:
				var x = components[1].x;
				var y = components[1].y;
				var z = components[1].z;
				var w = components[1].w;

				if (orientationStyle == Orientation3D.AXIS_ANGLE)
				{
					x *= Math.sin(w / 2);
					y *= Math.sin(w / 2);
					z *= Math.sin(w / 2);
					w = Math.cos(w / 2);
				}

				rawData[0] = (1 - 2 * y * y - 2 * z * z) * scale[0];
				rawData[1] = (2 * x * y + 2 * w * z) * scale[1];
				rawData[2] = (2 * x * z - 2 * w * y) * scale[2];
				rawData[3] = 0;
				rawData[4] = (2 * x * y - 2 * w * z) * scale[4];
				rawData[5] = (1 - 2 * x * x - 2 * z * z) * scale[5];
				rawData[6] = (2 * y * z + 2 * w * x) * scale[6];
				rawData[7] = 0;
				rawData[8] = (2 * x * z + 2 * w * y) * scale[8];
				rawData[9] = (2 * y * z - 2 * w * x) * scale[9];
				rawData[10] = (1 - 2 * x * x - 2 * y * y) * scale[10];
				rawData[11] = 0;
				rawData[12] = components[0].x;
				rawData[13] = components[0].y;
				rawData[14] = components[0].z;
				rawData[15] = 1;
		}

		return true;
	}

	/**
		Uses the transformation matrix to transform a Vector3D object from one space
		coordinate to another. The returned Vector3D object holds the new coordinates
		after the transformation. All the matrix transformations including translation
		are applied to the Vector3D object.

		If the result of the `transformVector()` method was applied to the position of a
		display object, only the display object's position changes. The display object's
		rotation and scale elements remain the same.

		**Note:** This method automatically sets the w component of the passed Vector3D
		to 1.0.

		@param	v	A Vector3D object holding the coordinates that are going to be
		transformed.
		@returns	A Vector3D object with the transformed coordinates.
	**/
	public function transformVector(v:Vector3D):Vector3D
	{
		if (v == null)
		{
			throw new TypeError("Error #2007: Parameter vector must be non-null.", 2007);
		}

		var x = v.x;
		var y = v.y;
		var z = v.z;

		return new Vector3D((x * rawData[0] + y * rawData[4] + z * rawData[8] + rawData[12]),
			(x * rawData[1] + y * rawData[5] + z * rawData[9] + rawData[13]), (x * rawData[2] + y * rawData[6] + z * rawData[10] + rawData[14]),
			(x * rawData[3] + y * rawData[7] + z * rawData[11] + rawData[15]));
	}

	/**
		Uses the transformation matrix to transform a Vector3D object from one space
		coordinate to another. The returned Vector3D object holds the new coordinates
		after the transformation. All the matrix transformations including translation
		are applied to the Vector3D object.

		If the result of the `transformVector()` method was applied to the position of a
		display object, only the display object's position changes. The display object's
		rotation and scale elements remain the same.

		**Note:** This method automatically sets the w component of the passed Vector3D
		to 1.0.

		@param	v	A Vector3D object holding the coordinates that are going to be
		transformed.
		@param output An optional Vector3D object to be used and returned to
					  avoid the runtime creating a new object.
		@returns	A Vector3D object with the transformed coordinates.
	**/
	public function transformVectorToOutput(v:Vector3D, output:Vector3D):Vector3D
	{
		var x = v.x;
		var y = v.y;
		var z = v.z;

		if (output != null)
		{
			output.setTo((x * rawData[0] + y * rawData[4] + z * rawData[8] + rawData[12]), (x * rawData[1] + y * rawData[5] + z * rawData[9] + rawData[13]),
				(x * rawData[2] + y * rawData[6] + z * rawData[10] + rawData[14]));
			output.w = (x * rawData[3] + y * rawData[7] + z * rawData[11] + rawData[15]);
			return output;
		}
		return new Vector3D((x * rawData[0] + y * rawData[4] + z * rawData[8] + rawData[12]),
			(x * rawData[1] + y * rawData[5] + z * rawData[9] + rawData[13]), (x * rawData[2] + y * rawData[6] + z * rawData[10] + rawData[14]),
			(x * rawData[3] + y * rawData[7] + z * rawData[11] + rawData[15]));
	}

	/**
		Uses the transformation matrix to transform a Vector of Numbers from one
		coordinate space to another. The `tranformVectors()` method reads every three
		Numbers in the `vin` Vector object as a 3D coordinate (x,y,z) and places a
		transformed 3D coordinate in the `vout` Vector object. All the matrix
		transformations including translation are applied to the `vin` Vector object.
		You can use the `transformVectors()` method to render and transform a 3D object
		as a mesh. A mesh is a collection of vertices that defines the shape of the object.

		@param	vin	A Vector of Floats, where every three Numbers are a 3D coordinate
		(x,y,z) that is going to be transformed.
		@param	vout	A Vector of Floats, where every three Numbers are a 3D
		transformed coordinate (x,y,z).
	**/
	public function transformVectors(vin:Vector<Float>, vout:Vector<Float>):Void
	{
		if (vin == null)
		{
			throw new TypeError("Error #2007: Parameter vin must be non-null.", 2007);
		}

		if (vout == null)
		{
			throw new TypeError("Error #2007: Parameter vout must be non-null.", 2007);
		}

		var i = 0;
		var x:Float, y:Float, z:Float;

		while (i + 3 <= vin.length)
		{
			x = vin[i];
			y = vin[i + 1];
			z = vin[i + 2];

			vout[i] = x * rawData[0] + y * rawData[4] + z * rawData[8] + rawData[12];
			vout[i + 1] = x * rawData[1] + y * rawData[5] + z * rawData[9] + rawData[13];
			vout[i + 2] = x * rawData[2] + y * rawData[6] + z * rawData[10] + rawData[14];

			i += 3;
		}
	}

	/**
		Converts the current Matrix3D object to a matrix where the rows and columns are
		swapped. For example, if the current Matrix3D object's rawData contains the
		following 16 numbers, `1,2,3,4,11,12,13,14,21,22,23,24,31,32,33,34`, the
		`transpose()` method reads every four elements as a row and turns the rows into
		columns. The result is a matrix with the rawData of:
		`1,11,21,31,2,12,22,32,3,13,23,33,4,14,24,34`.

		The `transpose()` method replaces the current matrix with a transposed matrix.
		If you want to transpose a matrix without altering the current matrix, first copy
		the current matrix by using the `clone()` method and then apply the `transpose()`
		method to the copy.

		An orthogonal matrix is a square matrix whose transpose is equal to its inverse.
	**/
	public function transpose():Void
	{
		var oRawData = rawData.copy();
		rawData[1] = oRawData[4];
		rawData[2] = oRawData[8];
		rawData[3] = oRawData[12];
		rawData[4] = oRawData[1];
		rawData[6] = oRawData[9];
		rawData[7] = oRawData[13];
		rawData[8] = oRawData[2];
		rawData[9] = oRawData[6];
		rawData[11] = oRawData[14];
		rawData[12] = oRawData[3];
		rawData[13] = oRawData[7];
		rawData[14] = oRawData[11];
	}

	// The rotation of appendRotation() and prependRotation()
	@:noCompletion private static function __getRotation(degrees:Float, axis:Vector3D, pivotPoint:Vector3D):Matrix3D
	{
		if (axis == null)
		{
			throw new TypeError("Error #2007: Parameter axis must be non-null.", 2007);
		}

		var tx = 0.0, ty = 0.0, tz = 0.0;

		if (pivotPoint != null)
		{
			tx = pivotPoint.x;
			ty = pivotPoint.y;
			tz = pivotPoint.z;
		}

		var radian = degrees * Math.PI / 180;
		var cos = Math.cos(radian);
		var sin = Math.sin(radian);
		var ccos = 1 - cos;
		var x = axis.x;
		var y = axis.y;
		var z = axis.z;
		var x2 = x * x;
		var y2 = y * y;
		var z2 = z * z;
		var ls = x2 + y2 + z2;
		var m = new Matrix3D();
		var d = m.rawData;

		if (ls == 0)
		{
			// Only the part of the rotation that needs no axis is left, as Flash does it: a scale by the
			// cosine around the pivot
			d[0] = d[5] = d[10] = cos;
			d[12] = tx * ccos;
			d[13] = ty * ccos;
			d[14] = tz * ccos;
			return m;
		}

		var l = Math.sqrt(ls);
		x /= l;
		y /= l;
		z /= l;
		x2 /= ls;
		y2 /= ls;
		z2 /= ls;

		d[0] = x2 + (y2 + z2) * cos;
		d[1] = x * y * ccos + z * sin;
		d[2] = x * z * ccos - y * sin;
		d[4] = x * y * ccos - z * sin;
		d[5] = y2 + (x2 + z2) * cos;
		d[6] = y * z * ccos + x * sin;
		d[8] = x * z * ccos + y * sin;
		d[9] = y * z * ccos - x * sin;
		d[10] = z2 + (x2 + y2) * cos;
		d[12] = (tx * (y2 + z2) - x * (ty * y + tz * z)) * ccos + (ty * z - tz * y) * sin;
		d[13] = (ty * (x2 + z2) - y * (tx * x + tz * z)) * ccos + (tz * x - tx * z) * sin;
		d[14] = (tz * (x2 + y2) - z * (tx * x + ty * y)) * ccos + (tx * y - ty * x) * sin;

		return m;
	}

	@:noCompletion private static function __getAxisRotation(x:Float, y:Float, z:Float, degrees:Float):Matrix3D
	{
		var m = new Matrix3D();

		var a1 = new Vector3D(x, y, z);
		var rad = -degrees * (Math.PI / 180);
		var c = Math.cos(rad);
		var s = Math.sin(rad);
		var t = 1.0 - c;

		m.rawData[0] = c + a1.x * a1.x * t;
		m.rawData[5] = c + a1.y * a1.y * t;
		m.rawData[10] = c + a1.z * a1.z * t;

		var tmp1 = a1.x * a1.y * t;
		var tmp2 = a1.z * s;
		m.rawData[4] = tmp1 + tmp2;
		m.rawData[1] = tmp1 - tmp2;
		tmp1 = a1.x * a1.z * t;
		tmp2 = a1.y * s;
		m.rawData[8] = tmp1 - tmp2;
		m.rawData[2] = tmp1 + tmp2;
		tmp1 = a1.y * a1.z * t;
		tmp2 = a1.x * s;
		m.rawData[9] = tmp1 + tmp2;
		m.rawData[6] = tmp1 - tmp2;

		return m;
	}

	// The frame pointAt() turns to, as AIR 32 gives it, as 18 numbers: the directions it turns to, d
	// (toward `pos` from the position), e (the screen's up, (0, -1, 0), made perpendicular to d) and f =
	// d x e, then the object's axes it turns from, a (`at`), b (`up` made perpendicular to a) and c = a x
	// b. The defaults are at = (0, 1, 0) and up = (0, 0, 1). Null where AIR leaves the matrix as it is:
	// `pos` at the position, straight up or down from it, or `at` and `up` parallel.
	@:noCompletion private function __getPointAtFrame(pos:Vector3D, at:Vector3D, up:Vector3D):Array<Float>
	{
		if (at == null) at = new Vector3D(0, 1, 0);
		if (up == null) up = new Vector3D(0, 0, 1);

		var d0 = pos.x - rawData[12], d1 = pos.y - rawData[13], d2 = pos.z - rawData[14];
		var length = Math.sqrt(d0 * d0 + d1 * d1 + d2 * d2);
		if (length == 0) return null;
		d0 /= length;
		d1 /= length;
		d2 /= length;

		// (0, -1, 0) less its part along d
		var e0 = d1 * d0, e1 = -1 + d1 * d1, e2 = d1 * d2;
		length = Math.sqrt(e0 * e0 + e1 * e1 + e2 * e2);
		if (length == 0) return null;
		e0 /= length;
		e1 /= length;
		e2 /= length;

		var a0 = at.x, a1 = at.y, a2 = at.z;
		length = Math.sqrt(a0 * a0 + a1 * a1 + a2 * a2);
		if (length == 0) return null;
		a0 /= length;
		a1 /= length;
		a2 /= length;

		var dot = up.x * a0 + up.y * a1 + up.z * a2;
		var b0 = up.x - dot * a0, b1 = up.y - dot * a1, b2 = up.z - dot * a2;
		length = Math.sqrt(b0 * b0 + b1 * b1 + b2 * b2);
		if (length == 0) return null;
		b0 /= length;
		b1 /= length;
		b2 /= length;

		return [
			d0, d1, d2,
			e0, e1, e2,
			d1 * e2 - d2 * e1, d2 * e0 - d0 * e2, d0 * e1 - d1 * e0,
			a0, a1, a2,
			b0, b1, b2,
			a1 * b2 - a2 * b1, a2 * b0 - a0 * b2, a0 * b1 - a1 * b0
		];
	}

	// Sets the matrix's 3 x 3 part to the rotation taking the frame's a, b and c to d, e and f, with d
	// scaled by `scaleD`, e by `scaleE` and f by `scaleF`: element (i, j) is the sum of d_i a_j and the
	// others; the translation is kept and the w row cleared
	@:noCompletion private function __setPointAtFrame(frame:Array<Float>, scaleD:Float, scaleE:Float, scaleF:Float):Void
	{
		for (j in 0...3)
		{
			for (i in 0...3)
			{
				rawData[j * 4 + i] = frame[i] * scaleD * frame[9 + j] + frame[3 + i] * scaleE * frame[12 + j] + frame[6 + i] * scaleF * frame[15 + j];
			}

			rawData[j * 4 + 3] = 0;
		}

		rawData[15] = 1;
	}

	// Flash's decomposition, as AIR 32 gives it: the axes are made perpendicular first (Gram-Schmidt), so a
	// skew is dropped and the scales are the lengths left, a mirrored matrix gets a negative z scale, and
	// the rotation is that of the perpendicular axes: Euler angles with no special case where y is 90
	// degrees, a quaternion, or the axis and angle of that quaternion. A w row takes part in making the axes
	// perpendicular, not in their lengths.
	@:noCompletion private function __decompose(orientationStyle:Orientation3D, pos:Vector3D, rot:Vector3D, scale:Vector3D):Void
	{
		var m = rawData;
		pos.setTo(m[12], m[13], m[14]);
		pos.w = 0;

		var x0 = m[0], x1 = m[1], x2 = m[2], x3 = m[3];
		var scaleX = Math.sqrt(x0 * x0 + x1 * x1 + x2 * x2);

		if (scaleX != 0)
		{
			x0 /= scaleX;
			x1 /= scaleX;
			x2 /= scaleX;
			x3 /= scaleX;
		}

		var y0 = m[4], y1 = m[5], y2 = m[6], y3 = m[7];
		var dot = y0 * x0 + y1 * x1 + y2 * x2 + y3 * x3;
		y0 -= dot * x0;
		y1 -= dot * x1;
		y2 -= dot * x2;
		y3 -= dot * x3;
		var scaleY = Math.sqrt(y0 * y0 + y1 * y1 + y2 * y2);

		if (scaleY != 0)
		{
			y0 /= scaleY;
			y1 /= scaleY;
			y2 /= scaleY;
			y3 /= scaleY;
		}

		// Both from the column as it is: with a w row, taking x away first would change what y takes
		var z0 = m[8], z1 = m[9], z2 = m[10], z3 = m[11];
		var dotX = z0 * x0 + z1 * x1 + z2 * x2 + z3 * x3;
		var dotY = z0 * y0 + z1 * y1 + z2 * y2 + z3 * y3;
		z0 -= dotX * x0 + dotY * y0;
		z1 -= dotX * x1 + dotY * y1;
		z2 -= dotX * x2 + dotY * y2;
		var scaleZ = Math.sqrt(z0 * z0 + z1 * z1 + z2 * z2);

		if (scaleZ != 0)
		{
			z0 /= scaleZ;
			z1 /= scaleZ;
			z2 /= scaleZ;
		}

		scaleX = __getAxisScale(scaleX);
		scaleY = __getAxisScale(scaleY);
		scaleZ = __getAxisScale(scaleZ);

		if (m[0] * (m[5] * m[10] - m[6] * m[9]) - m[1] * (m[4] * m[10] - m[6] * m[8]) + m[2] * (m[4] * m[9] - m[5] * m[8]) < 0)
		{
			scaleZ = -scaleZ;
			z0 = -z0;
			z1 = -z1;
			z2 = -z2;
		}

		scale.setTo(scaleX, scaleY, scaleZ);
		scale.w = 0;

		if (orientationStyle == Orientation3D.EULER_ANGLES)
		{
			rot.setTo(Math.atan2(y2, z2), Math.asin(-x2), Math.atan2(x1, x0));
			rot.w = 0;
			return;
		}

		__getQuaternion(x0, x1, x2, y0, y1, y2, z0, z1, z2, rot);

		if (orientationStyle == Orientation3D.QUATERNION)
		{
			return;
		}

		// The axis and angle of the quaternion, none for no rotation
		var length = Math.sqrt(rot.x * rot.x + rot.y * rot.y + rot.z * rot.z);

		if (length > 0)
		{
			rot.setTo(rot.x / length, rot.y / length, rot.z / length);
			rot.w = 2 * Math.atan2(length, rot.w);
		}
		else
		{
			rot.setTo(0, 0, 0);
			rot.w = 0;
		}
	}

	// The scale as decompose() gives it: Flash reads a length less than 0.001 away from 1 as 1, compared as
	// it keeps numbers (float32)
	@:noCompletion private static function __getAxisScale(length:Float):Float
	{
		return Math.abs(__toFloat32(length) - 1) < 0.001 ? 1 : length;
	}

	// The quaternion, into `output`, of the rotation whose columns are x, y and z; past a half turn, from its
	// largest component, the first on a tie, as AIR 32 gives it. The diagonal is compared as Flash keeps
	// numbers (float32), so that a tie there is one here.
	@:noCompletion private static function __getQuaternion(x0:Float, x1:Float, x2:Float, y0:Float, y1:Float, y2:Float, z0:Float, z1:Float, z2:Float,
			output:Vector3D):Void
	{
		var trace = x0 + y1 + z2;
		var diagonalX = __toFloat32(x0);
		var diagonalY = __toFloat32(y1);
		var diagonalZ = __toFloat32(z2);

		if (trace > 0)
		{
			var w = Math.sqrt(1 + trace) / 2;
			output.setTo((y2 - z1) / (4 * w), (z0 - x2) / (4 * w), (x1 - y0) / (4 * w));
			output.w = w;
		}
		else if (diagonalX >= diagonalY && diagonalX >= diagonalZ)
		{
			var x = Math.sqrt(1 + x0 - y1 - z2) / 2;
			output.setTo(x, (x1 + y0) / (4 * x), (z0 + x2) / (4 * x));
			output.w = (y2 - z1) / (4 * x);
		}
		else if (diagonalY >= diagonalZ)
		{
			var y = Math.sqrt(1 + y1 - x0 - z2) / 2;
			output.setTo((x1 + y0) / (4 * y), y, (y2 + z1) / (4 * y));
			output.w = (z0 - x2) / (4 * y);
		}
		else
		{
			var z = Math.sqrt(1 + z2 - x0 - y1) / 2;
			output.setTo((z0 + x2) / (4 * z), (y2 + z1) / (4 * z), z);
			output.w = (x1 - y0) / (4 * z);
		}
	}

	// This matrix's quaternion as interpolateTo() takes it: from the 3 x 3 part as it is, a scale included,
	// then brought to a length of 1
	@:noCompletion private function __getInterpolationQuaternion():Vector3D
	{
		var quaternion = new Vector3D();
		__getQuaternion(rawData[0], rawData[1], rawData[2], rawData[4], rawData[5], rawData[6], rawData[8], rawData[9], rawData[10], quaternion);
		__normalizeQuaternion(quaternion);
		return quaternion;
	}

	@:noCompletion private static function __normalizeQuaternion(quaternion:Vector3D):Void
	{
		var length = Math.sqrt(quaternion.x * quaternion.x + quaternion.y * quaternion.y + quaternion.z * quaternion.z + quaternion.w * quaternion.w);
		quaternion.x /= length;
		quaternion.y /= length;
		quaternion.z /= length;
		quaternion.w /= length;
	}

	// Sets this matrix to a rotation at `position`, with no scale: `percent`, kept from 0 to 1, of the
	// shortest turn from the quaternion `from` to the quaternion `to`
	@:noCompletion private function __setInterpolated(from:Vector3D, to:Vector3D, percent:Float, position:Vector3D):Void
	{
		var dot = from.x * to.x + from.y * to.y + from.z * to.z + from.w * to.w;
		// Between equal ones the angle is 0, or NaN where rounding takes the cosine past 1: `from` stays
		var angle = Math.acos(Math.abs(dot));
		var sin = Math.sin(angle);
		var weightFrom = 1.0, weightTo = 0.0;

		if (sin > 0)
		{
			weightFrom = Math.sin((1 - percent) * angle) / sin;
			weightTo = Math.sin(percent * angle) / sin;
		}

		// A quaternion and its negative are the same turn: the nearer one makes the way short
		if (dot < 0) weightTo = -weightTo;

		var rotation = new Vector3D(weightFrom * from.x + weightTo * to.x, weightFrom * from.y + weightTo * to.y, weightFrom * from.z + weightTo * to.z,
			weightFrom * from.w + weightTo * to.w);
		__normalizeQuaternion(rotation);

		var components = new Vector<Vector3D>();
		components.push(position);
		components.push(rotation);
		components.push(new Vector3D(1, 1, 1));
		recompose(components, Orientation3D.QUATERNION);
	}

	// Whether the matrix can be a display object's: Flash looks at the determinant as a 32-bit float, where
	// one below about 1e-45 is 0
	@:noCompletion private inline function __isInvertible():Bool
	{
		return __toFloat32(determinant) != 0;
	}

	// A number as Flash's matrices keep it, a 32-bit float
	@:noCompletion private static inline function __toFloat32(value:Float):Float
	{
		return FPHelper.i32ToFloat(FPHelper.floatToI32(value));
	}

	// Getters & Setters
	private function get_determinant():Float
	{
		if (rawData[3] == 0 && rawData[7] == 0 && rawData[11] == 0)
		{
			// The translation has no part in it then, not even one that is infinite or not a number
			return rawData[15] * (rawData[0] * (rawData[5] * rawData[10] - rawData[6] * rawData[9])
				- rawData[4] * (rawData[1] * rawData[10] - rawData[2] * rawData[9])
				+ rawData[8] * (rawData[1] * rawData[6] - rawData[2] * rawData[5]));
		}

		return 1 * ((rawData[0] * rawData[5] - rawData[4] * rawData[1]) * (rawData[10] * rawData[15] - rawData[14] * rawData[11])
			- (rawData[0] * rawData[9] - rawData[8] * rawData[1]) * (rawData[6] * rawData[15] - rawData[14] * rawData[7])
			+ (rawData[0] * rawData[13] - rawData[12] * rawData[1]) * (rawData[6] * rawData[11] - rawData[10] * rawData[7])
			+ (rawData[4] * rawData[9] - rawData[8] * rawData[5]) * (rawData[2] * rawData[15] - rawData[14] * rawData[3])
			- (rawData[4] * rawData[13] - rawData[12] * rawData[5]) * (rawData[2] * rawData[11] - rawData[10] * rawData[3])
			+ (rawData[8] * rawData[13] - rawData[12] * rawData[9]) * (rawData[2] * rawData[7] - rawData[6] * rawData[3]));
	}

	private function get_position():Vector3D
	{
		return new Vector3D(rawData[12], rawData[13], rawData[14]);
	}

	private function set_position(val:Vector3D):Vector3D
	{
		if (val == null) return val;

		rawData[12] = val.x;
		rawData[13] = val.y;
		rawData[14] = val.z;
		return val;
	}
	private function set_rawData(value:Vector<Float>):Vector<Float>
	{
		if (value != null && value.length == 16)
		{
			rawData = value.concat();
		}

		return value;
	}

}
#else
typedef Matrix3D = flash.geom.Matrix3D;
#end
