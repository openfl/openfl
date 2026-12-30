package openfl.geom;

#if !flash
import openfl.errors.TypeError;
import openfl.Vector;

/**
	The Utils3D class contains static methods that simplify the implementation of
	certain three-dimensional matrix operations.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.geom.Matrix3D)
class Utils3D
{
	/**
		Interpolates the orientation of an object toward a position. The `pointTowards()`
		method combines the functionality of the `Matrix3D.pointAt()` and
		`Matrix3D.interpolateTo()` methods.

		The `pointTowards()` method allows for in-place modification to the orientation.
		It decomposes the Matrix3D of the display object and replaces the rotation
		elements by ones that make a percent turn toward the position of the target. The
		object can make an incremental turn toward the target while still moving in its
		own direction. The consecutive calls to the `pointTowards()` followed by a
		translation method can produce the animation of an object chasing or following a
		moving target. First point the object a percent point toward the target, then
		incrementally move the object along an axis.

		@param	percent	A Number between 0 and 1 that incrementally turns the object
		toward the target.
		@param	mat	The Matrix3D property of the object that is transformed.
		@param	pos	The world-relative position of the target object. World-relative
		defines the transformation of the object relative to the world space and
		coordinates, where all objects are positioned.
		@param	at	The object-relative vector that defines where the display object is
		pointing. Object-relative defines the transformation of the object relative to the
		object space, the object's own frame of reference and coordinate system. Default
		value is (0,1,0), as `Matrix3D.pointAt()`'s.
		@param	up	The object-relative vector that defines "up" for the display object.
		If the object is drawn looking down from the above, the +z axis is its "up"
		vector. Object-relative defines the transformation of the object relative to the
		object space, the object's own frame of reference and coordinate system. Default
		value is (0,0,1), as `Matrix3D.pointAt()`'s.
		@returns	A modified version of the Matrix3D object specified in the second
		parameter. To transform the display object using the `pointTowards()` method, set
		the Matrix3D property of the display object to the returned Matrix3D object.
	**/
	public static function pointTowards(percent:Float, mat:Matrix3D, pos:Vector3D, at:Vector3D = null, up:Vector3D = null):Matrix3D
	{
		return pointTowardsToOutput(percent, mat, pos, at, up, null);
	}

	/**
		Interpolates the orientation of an object toward a position, as `pointTowards()`
		does, into `output` when it is not null rather than a new Matrix3D object.

		@param	percent	A Number between 0 and 1 that incrementally turns the object
		toward the target.
		@param	mat	The Matrix3D property of the object that is transformed.
		@param	pos	The world-relative position of the target object.
		@param	at	The object-relative vector that defines where the display object is
		pointing, (0,1,0) by default.
		@param	up	The object-relative vector that defines "up" for the display object,
		(0,0,1) by default.
		@param	output	An optional Matrix3D object to write the result into.
		@returns	The Matrix3D object holding the result.
	**/
	public static function pointTowardsToOutput(percent:Float, mat:Matrix3D, pos:Vector3D, at:Vector3D = null, up:Vector3D = null,
			output:Matrix3D = null):Matrix3D
	{
		if (mat == null)
		{
			throw new TypeError("Error #2007: Parameter fromMat must be non-null.", 2007);
		}

		if (pos == null)
		{
			throw new TypeError("Error #2007: Parameter target must be non-null.", 2007);
		}

		var frame = mat.__getPointAtFrame(pos, at, up);

		if (frame == null)
		{
			// Nothing to turn toward: a copy of `mat`, with its scale
			if (output == null) return mat.clone();
			output.copyFrom(mat);
			return output;
		}

		// As AIR 32 gives it: the rotation of `mat` turned toward the one Matrix3D.pointAt() sets, by
		// `percent` (from 0 to 1) of the shortest turn between their quaternions, at the position of
		// `mat`, with no scale
		var position = new Vector3D();
		var from = new Vector3D();
		var scale = new Vector3D();
		mat.__decompose(Orientation3D.QUATERNION, position, from, scale);

		var target = new Matrix3D();
		target.__setPointAtFrame(frame, 1, 1, 1);
		var to = new Vector3D();
		target.__decompose(Orientation3D.QUATERNION, new Vector3D(), to, scale);

		if (output == null) output = new Matrix3D();
		output.__setInterpolated(from, to, percent < 0 ? 0 : (percent > 1 ? 1 : percent), position);
		return output;
	}

	/**
		Using a projection Matrix3D object, projects a Vector3D object from one space
		coordinate to another. The `projectVector()` method is like the
		`Matrix3D.transformVector()` method except that the `projectVector()` method
		divides the x, y, and z elements of the original Vector3D object by the
		projection depth value. The depth value is the distance from the eye to the
		Vector3D object in view or eye space. The default value for this distance is the
		value of the z element.

		@param	m	A projection Matrix3D object that implements the projection
		transformation. If a display object has a PerspectiveProjection object, you can
		use the `perspectiveProjection.toMatrix()` method to produce a projection Matrix3D
		object that applies to the children of the display object. For more advance
		projections, use the `matrix3D.rawData` property to create a custom projection
		matrix. There is no built-in Matrix3D method for creating a projection Matrix3D
		object.
		@param	v	The Vector3D object that is projected to a new space coordinate.
		@returns	A new Vector3D with a transformed space coordinate, and the projection
		depth in its `w`.
	**/
	public static function projectVector(m:Matrix3D, v:Vector3D):Vector3D
	{
		return projectVectorToOutput(m, v, null);
	}

	/**
		Using a projection Matrix3D object, projects a Vector3D object from one space
		coordinate to another. The `projectVector()` method is like the
		`Matrix3D.transformVector()` method except that the `projectVector()` method
		divides the x, y, and z elements of the original Vector3D object by the
		projection depth value. The depth value is the distance from the eye to the
		Vector3D object in view or eye space. The default value for this distance is the
		value of the z element.

		@param	m	A projection Matrix3D object that implements the projection
		transformation. If a display object has a PerspectiveProjection object, you can
		use the `perspectiveProjection.toMatrix()` method to produce a projection Matrix3D
		object that applies to the children of the display object. For more advance
		projections, use the `matrix3D.rawData` property to create a custom projection
		matrix. There is no built-in Matrix3D method for creating a projection Matrix3D
		object.
		@param	v	The Vector3D object that is projected to a new space coordinate.
		@param output An optional Vector3D object that will be used for the
					  output rather than creating a new Vector3D object
		@returns	The Vector3D with a transformed space coordinate, and the projection
		depth in its `w`.
	**/
	public static function projectVectorToOutput(m:Matrix3D, v:Vector3D, output:Vector3D):Vector3D
	{
		if (m == null)
		{
			throw new TypeError("Error #2007: Parameter matrix must be non-null.", 2007);
		}

		if (v == null)
		{
			throw new TypeError("Error #2007: Parameter vector must be non-null.", 2007);
		}

		if (output == null)
		{
			output = new Vector3D();
		}

		var n = m.rawData;
		var w = v.x * n[3] + v.y * n[7] + v.z * n[11] + n[15];

		output.setTo((v.x * n[0] + v.y * n[4] + v.z * n[8] + n[12]) / w, (v.x * n[1] + v.y * n[5] + v.z * n[9] + n[13]) / w,
			(v.x * n[2] + v.y * n[6] + v.z * n[10] + n[14]) / w);
		output.w = w;

		return output;
	}

	/**
		Using a projection Matrix3D object, projects a Vector of three-dimensional space
		coordinates (`verts`) to a Vector of two-dimensional space coordinates
		(`projectedVerts`). The projected Vector object should be pre-allocated before it
		is used as a parameter.

		The `projectVectors()` method also sets the t value of the uvt data. You should
		pre-allocate a Vector that can hold the uvts data for each projected Vector set of
		coordinates. Also specify the u and v values of the uvt data. The uvt data is a
		Vector of normalized coordinates used for texture mapping. In UV coordinates,
		(0,0) is the upper left of the bitmap, and (1,1) is the lower right of the bitmap.

		This method can be used in conjunction with the `Graphics.drawTriangles()` method
		and the GraphicsTrianglePath class.

		@param	m	A projection Matrix3D object that implements the projection
		transformation. You can produce a projection Matrix3D object using the
		`Matrix3D.rawData` property.
		@param	verts	A Vector of Floats, where every three Floats represent the x, y,
		and z coordinates of a three-dimensional space, like `Vector3D(x,y,z)`.
		@param	projectedVerts	A vector of Floats, where every two Floats represent a
		projected two-dimensional coordinate, like Point(x,y). You should pre-allocate the
		Vector. The `projectVectors()` method fills the values for each projected point,
		from the start of the Vector, and makes it longer when it is too short.
		@param	uvts	A vector of Floats, where every three Floats represent the u, v,
		and t elements of the uvt data. The u and v are the texture coordinate for each
		projected point. The t value is the projection depth value, the distance from
		the eye to the Vector3D object in the view or eye space. You should pre-allocate
		the Vector and specify the u and v values. The projectVectors method fills the t
		value for each projected point, with 1 divided by its depth.
	**/
	public static function projectVectors(m:Matrix3D, verts:Vector<Float>, projectedVerts:Vector<Float>, uvts:Vector<Float>):Void
	{
		if (verts != null && (verts.length == 0 || verts.length % 3 != 0) && (m == null || projectedVerts == null || uvts == null))
		{
			// Flash throws an error, but earlier versions looked at the length first and had nothing to do
			return;
		}

		if (m == null)
		{
			throw new TypeError("Error #2007: Parameter matrix must be non-null.", 2007);
		}

		if (verts == null)
		{
			throw new TypeError("Error #2007: Parameter vertices must be non-null.", 2007);
		}

		if (projectedVerts == null)
		{
			throw new TypeError("Error #2007: Parameter projectedVertices must be non-null.", 2007);
		}

		if (uvts == null)
		{
			throw new TypeError("Error #2007: Parameter uvts must be non-null.", 2007);
		}

		var n = m.rawData;
		var count = Std.int(verts.length / 3);

		if (uvts.length < count * 3) uvts.length = count * 3;

		for (i in 0...count)
		{
			var x = verts[i * 3];
			var y = verts[i * 3 + 1];
			var z = verts[i * 3 + 2];
			var w = x * n[3] + y * n[7] + z * n[11] + n[15];

			projectedVerts[i * 2] = (x * n[0] + y * n[4] + z * n[8] + n[12]) / w;
			projectedVerts[i * 2 + 1] = (x * n[1] + y * n[5] + z * n[9] + n[13]) / w;
			uvts[i * 3 + 2] = 1 / w;
		}
	}
}
#else
typedef Utils3D = flash.geom.Utils3D;
#end
