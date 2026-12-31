package openfl.display._internal;

#if !flash
import openfl.display._internal.CairoGraphics;
import openfl.display._internal.CanvasGraphics;
import openfl.display._internal.DrawCommandReader;
import openfl.utils._internal.Float32Array;
import openfl.utils._internal.UInt16Array;
import openfl.display.BitmapData;
import openfl.display.Graphics;
import openfl.display.OpenGLRenderer;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if lime
import lime.math.ARGB;
#end
#if gl_stats
import openfl.display._internal.stats.Context3DStats;
import openfl.display._internal.stats.DrawCallContext;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display3D.Context3D)
@:access(openfl.display3D.VertexBuffer3D)
@:access(openfl.display._internal.Context3DBuffer)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.Graphics)
@:access(openfl.display.Shader)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@SuppressWarnings("checkstyle:FieldDocComment")
class Context3DGraphics
{
	private static var blankBitmapData = new BitmapData(1, 1, false, 0);
	private static var maskRender:Bool;
	private static var shownOn:Rectangle = new Rectangle();
	private static var tempColorTransform = new ColorTransform(1, 1, 1, 1, 0, 0, 0, 0);
	private static var tempVerticesVector:Vector<Float> = new Vector<Float>();
	private static var tempIndicesVector:Vector<Int> = new Vector<Int>();
	private static var tempUvtVector:Vector<Float> = new Vector<Float>();
	private static var tempScale9VerticesVector:Vector<Float>;
	private static var renderOrHitTestReader:DrawCommandReader = new DrawCommandReader(null);
	private static var buildBufferReader:DrawCommandReader = new DrawCommandReader(null);
	private static inline var RECTS_PER_GROUP:Int = 32;

	private static var tempRects:Array<Rectangle> = [];
	// The bounds of every 32 of the rectangles, which spares comparing each one with all the others
	private static var tempRectGroups:Array<Rectangle> = [];

	private static function buildBuffer(graphics:Graphics, renderer:OpenGLRenderer):Void
	{
		var quadBufferPosition = 0;
		var triangleIndexBufferPosition = 0;
		var vertexBufferPosition = 0;
		var vertexBufferPositionUVT = 0;
		var bounds = graphics.__bounds;

		var data = buildBufferReader;
		data.reset();
		data.buffer = graphics.__commands;

		var context = renderer.__context3D;

		var tileRect = Rectangle.__pool.get();
		var tileTransform = Matrix.__pool.get();

		var bitmap:BitmapData = null;
		var hasShaderFill = false;
		var bitmapMatrix:Matrix = null;
		// Leads from the shape to the coordinates of a shader whose fill has a matrix
		var shaderInverse:Matrix = null;
		var shaderBitmap:BitmapData = null;

		var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
		// no scale9Grid for masks
		// no scale9Grid for rotation 0.02 degrees or higher (less than 0.02 is allowed in flash)
		var hasScale9Grid = scale9Grid != null && !graphics.__owner.__isMask && graphics.__owner.__isUpright();
		if (!hasScale9Grid)
		{
			scale9Grid = null;
		}

		inline function buildDrawTrianglesBuffer(vertices:Vector<Float>, indices:Vector<Int>, uvtData:Vector<Float>, culling:TriangleCulling):Void
		{
			if (hasScale9Grid)
			{
				if (tempScale9VerticesVector == null)
				{
					tempScale9VerticesVector = new Vector<Float>(vertices.length);
				}
				else
				{
					tempScale9VerticesVector.length = vertices.length;
				}
				var i = 0;
				var length = vertices.length;
				var isX = true;
				while (i < length)
				{
					if (isX)
					{
						tempScale9VerticesVector[i] = bounds.x
							+ (toScale9Position(vertices[i] - bounds.x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width,
								graphics.__owner.scaleX) / Math.abs(graphics.__owner.scaleX));
					}
					else
					{
						tempScale9VerticesVector[i] = bounds.y
							+ (toScale9Position(vertices[i] - bounds.y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height,
								graphics.__owner.scaleY) / Math.abs(graphics.__owner.scaleY));
					}
					i++;
					isX = !isX;
				}
				vertices = tempScale9VerticesVector;
			}

			if (shaderInverse != null && uvtData == null)
			{
				uvtData = tempUvtVector;
				populateShaderUvtVector(vertices, shaderInverse, shaderBitmap, uvtData);
			}
			else if (bitmap != null && uvtData == null)
			{
				uvtData = tempUvtVector;
				populateUvtVector(vertices, bitmap, uvtData);
			}

			var hasIndices = (indices != null);
			var numVertices = Math.floor(vertices.length / 2);
			var length = hasIndices ? indices.length : numVertices;

			var hasUVData = (uvtData != null);
			var hasUVTData = (hasUVData && uvtData.length >= (numVertices * 3));
			var vertLength = hasUVTData ? 4 : 2;
			var uvStride = hasUVTData ? 3 : 2;

			var dataPerVertex = vertLength + 2;
			var vertexOffset = hasUVTData ? vertexBufferPositionUVT : vertexBufferPosition;

			// TODO: Use index buffer for indexed render

			// if (hasIndices) resizeIndexBuffer (graphics, false, triangleIndexBufferPosition + length);
			resizeVertexBuffer(graphics, hasUVTData, vertexOffset + (length * dataPerVertex));

			// var indexBufferData = graphics.__triangleIndexBufferData;
			var vertexBufferData = hasUVTData ? graphics.__vertexBufferDataUVT : graphics.__vertexBufferData;
			var offset:Int;
			var vertOffset:Int;
			var uvOffset:Int;
			var t:Float;

			for (i in 0...length)
			{
				offset = vertexOffset + (i * dataPerVertex);
				vertOffset = hasIndices ? indices[i] * 2 : i * 2;
				uvOffset = hasIndices ? indices[i] * uvStride : i * uvStride;

				// if (hasIndices) indexBufferData[triangleIndexBufferPosition + i] = indices[i];

				if (hasUVTData)
				{
					t = uvtData[uvOffset + 2];

					vertexBufferData[offset + 0] = vertices[vertOffset] / t;
					vertexBufferData[offset + 1] = vertices[vertOffset + 1] / t;
					vertexBufferData[offset + 2] = 0;
					vertexBufferData[offset + 3] = 1 / t;
				}
				else
				{
					vertexBufferData[offset + 0] = vertices[vertOffset];
					vertexBufferData[offset + 1] = vertices[vertOffset + 1];
				}

				vertexBufferData[offset + vertLength] = hasUVData ? uvtData[uvOffset] : 0;
				vertexBufferData[offset + vertLength + 1] = hasUVData ? uvtData[uvOffset + 1] : 0;
			}

			// if (hasIndices) triangleIndexBufferPosition += length;
			if (hasUVTData)
			{
				vertexBufferPositionUVT += length * dataPerVertex;
			}
			else
			{
				vertexBufferPosition += length * dataPerVertex;
			}
		}

		for (type in graphics.__commands.types)
		{
			switch (type)
			{
				case BEGIN_BITMAP_FILL:
					var c = data.readBeginBitmapFill();
					bitmap = c.bitmap;
					bitmapMatrix = c.matrix;
					shaderInverse = null;
					hasShaderFill = false;

				case BEGIN_GRADIENT_FILL:
					bitmap = null;
					bitmapMatrix = null;
					shaderInverse = null;
					hasShaderFill = false;
					data.skip(type);

				case BEGIN_FILL:
					bitmap = null;
					bitmapMatrix = null;
					shaderInverse = null;
					hasShaderFill = false;
					data.skip(type);

				case BEGIN_SHADER_FILL:
					var c = data.readBeginShaderFill();
					var shaderBuffer = c.shaderBuffer;

					bitmap = null;
					bitmapMatrix = c.matrix;
					shaderInverse = null;
					hasShaderFill = (shaderBuffer != null);

					if (shaderBuffer != null)
					{
						for (i in 0...shaderBuffer.inputCount)
						{
							if (shaderBuffer.inputRefs[i] == shaderBuffer.shader.__bitmap)
							{
								bitmap = shaderBuffer.inputs[i];
								break;
							}
						}

						if (bitmapMatrix != null)
						{
							shaderInverse = bitmapMatrix.clone();
							shaderInverse.invert();
							shaderBitmap = getShaderBitmap(shaderBuffer, bitmap);
						}
					}

				case DRAW_QUADS:
					var c = data.readDrawQuads();
					var rects = c.rects;
					var indices = c.indices;
					var transforms = c.transforms;

					#if cpp
					var rects:Array<Float> = rects == null ? null : untyped (rects).__array;
					var indices:Array<Int> = indices == null ? null : untyped (indices).__array;
					var transforms:Array<Float> = transforms == null ? null : untyped (transforms).__array;
					#end

					var hasIndices = (indices != null);
					var transformABCD = false, transformXY = false;

					var length = hasIndices ? indices.length : Math.floor(rects.length / 4);
					if (length == 0) return;

					if (transforms != null)
					{
						if (transforms.length >= length * 6)
						{
							transformABCD = true;
							transformXY = true;
						}
						else if (transforms.length >= length * 4)
						{
							transformABCD = true;
						}
						else if (transforms.length >= length * 2)
						{
							transformXY = true;
						}
					}

					var dataPerVertex = 4;
					var stride = dataPerVertex * 4;

					if (graphics.__quadBuffer == null)
					{
						graphics.__quadBuffer = new Context3DBuffer(context, QUADS, length, dataPerVertex);
					}
					else
					{
						graphics.__quadBuffer.resize(quadBufferPosition + length, dataPerVertex);
					}

					var vertexOffset:Int;
					var bitmapWidth:Int;
					var bitmapHeight:Int;
					var tileWidth:Float;
					var tileHeight:Float;
					var uvX:Float;
					var uvY:Float;
					var uvWidth:Float;
					var uvHeight:Float;
					var x:Float;
					var y:Float;
					var x2:Float;
					var y2:Float;
					var x3:Float;
					var y3:Float;
					var x4:Float;
					var y4:Float;
					var ri:Int;
					var ti:Int;

					var vertexBufferData = graphics.__quadBuffer.vertexBufferData;

					bitmapWidth = 1;
					bitmapHeight = 1;
					if (bitmap != null)
					{
						#if openfl_power_of_two
						while (bitmapWidth < bitmap.width)
						{
							bitmapWidth <<= 1;
						}
						while (bitmapHeight < bitmap.height)
						{
							bitmapHeight <<= 1;
						}
						#else
						bitmapWidth = bitmap.width;
						bitmapHeight = bitmap.height;
						#end
					}

					for (i in 0...length)
					{
						vertexOffset = (quadBufferPosition + i) * stride;

						ri = (hasIndices ? (indices[i] * 4) : i * 4);
						if (ri < 0) continue;

						if (hasScale9Grid)
						{
							var tileRectX = rects[ri];
							var tileRectY = rects[ri + 1];
							var tileRectWidth = rects[ri + 2];
							var tileRectHeight = rects[ri + 3];
							var scaledLeft = bounds.x
								+ (toScale9Position(tileRectX - bounds.x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width,
									graphics.__owner.scaleX) / graphics.__owner.scaleX);
							var scaledTop = bounds.y
								+ (toScale9Position(tileRectY - bounds.y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height,
									graphics.__owner.scaleY) / graphics.__owner.scaleY);
							var scaledRight = bounds.x
								+ (toScale9Position(tileRectX + tileRectWidth - bounds.x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width,
									graphics.__owner.scaleX) / graphics.__owner.scaleX);
							var scaledBottom = bounds.y
								+ (toScale9Position(tileRectY + tileRectHeight - bounds.y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height,
									graphics.__owner.scaleY) / graphics.__owner.scaleY);

							var scaledWidth = scaledRight - scaledLeft;
							var scaledHeight = scaledBottom - scaledTop;
							tileRect.setTo(scaledLeft, scaledTop, scaledWidth, scaledHeight);
						}
						else
						{
							tileRect.setTo(rects[ri], rects[ri + 1], rects[ri + 2], rects[ri + 3]);
						}

						tileWidth = tileRect.width;
						tileHeight = tileRect.height;

						if (tileWidth <= 0 || tileHeight <= 0)
						{
							continue;
						}

						if (transformABCD && transformXY)
						{
							ti = i * 6;
							tileTransform.setTo(transforms[ti], transforms[ti + 1], transforms[ti + 2], transforms[ti + 3], transforms[ti + 4],
								transforms[ti + 5]);
						}
						else if (transformABCD)
						{
							ti = i * 4;
							tileTransform.setTo(transforms[ti], transforms[ti + 1], transforms[ti + 2], transforms[ti + 3], tileRect.x, tileRect.y);
						}
						else if (transformXY)
						{
							ti = i * 2;
							tileTransform.tx = transforms[ti];
							tileTransform.ty = transforms[ti + 1];
						}
						else
						{
							tileTransform.tx = tileRect.x;
							tileTransform.ty = tileRect.y;
						}

						uvX = tileRect.x / bitmapWidth;
						uvY = tileRect.y / bitmapHeight;
						uvWidth = tileRect.right / bitmapWidth;
						uvHeight = tileRect.bottom / bitmapHeight;

						x = tileTransform.__transformX(0, 0);
						y = tileTransform.__transformY(0, 0);
						x2 = tileTransform.__transformX(tileWidth, 0);
						y2 = tileTransform.__transformY(tileWidth, 0);
						x3 = tileTransform.__transformX(0, tileHeight);
						y3 = tileTransform.__transformY(0, tileHeight);
						x4 = tileTransform.__transformX(tileWidth, tileHeight);
						y4 = tileTransform.__transformY(tileWidth, tileHeight);

						vertexBufferData[vertexOffset + 0] = x;
						vertexBufferData[vertexOffset + 1] = y;
						vertexBufferData[vertexOffset + 2] = uvX;
						vertexBufferData[vertexOffset + 3] = uvY;

						vertexBufferData[vertexOffset + dataPerVertex + 0] = x2;
						vertexBufferData[vertexOffset + dataPerVertex + 1] = y2;
						vertexBufferData[vertexOffset + dataPerVertex + 2] = uvWidth;
						vertexBufferData[vertexOffset + dataPerVertex + 3] = uvY;

						vertexBufferData[vertexOffset + (dataPerVertex * 2) + 0] = x3;
						vertexBufferData[vertexOffset + (dataPerVertex * 2) + 1] = y3;
						vertexBufferData[vertexOffset + (dataPerVertex * 2) + 2] = uvX;
						vertexBufferData[vertexOffset + (dataPerVertex * 2) + 3] = uvHeight;

						vertexBufferData[vertexOffset + (dataPerVertex * 3) + 0] = x4;
						vertexBufferData[vertexOffset + (dataPerVertex * 3) + 1] = y4;
						vertexBufferData[vertexOffset + (dataPerVertex * 3) + 2] = uvWidth;
						vertexBufferData[vertexOffset + (dataPerVertex * 3) + 3] = uvHeight;

						if (shaderInverse != null)
						{
							var width = shaderBitmap != null ? shaderBitmap.width : 1;
							var height = shaderBitmap != null ? shaderBitmap.height : 1;

							for (corner in 0...4)
							{
								var offset = vertexOffset + (dataPerVertex * corner);
								var shaderX:Float = vertexBufferData[offset];
								var shaderY:Float = vertexBufferData[offset + 1];

								// With a picture, the coordinates are those of the tile
								if (bitmap != null)
								{
									shaderX = (corner & 1) == 0 ? tileRect.x : tileRect.right;
									shaderY = corner < 2 ? tileRect.y : tileRect.bottom;
								}

								vertexBufferData[offset + 2] = shaderInverse.__transformX(shaderX, shaderY) / width;
								vertexBufferData[offset + 3] = shaderInverse.__transformY(shaderX, shaderY) / height;
							}
						}
					}

					quadBufferPosition += length;

				case DRAW_TRIANGLES:
					var c = data.readDrawTriangles();
					var vertices = c.vertices;
					var indices = c.indices;
					var uvtData = c.uvtData;
					var culling = c.culling;
					buildDrawTrianglesBuffer(vertices, indices, uvtData, culling);

				case DRAW_CIRCLE:
					var c = data.readDrawCircle();
					var x = c.x;
					var y = c.y;
					var radius = c.radius;

					var scaleX = graphics.__owner.scaleX;
					var scaleY = graphics.__owner.scaleY;

					PolygonFunctions.buildEllipseVerticesAndIndices(x - radius, y - radius, radius, radius, scaleX, scaleY, tempVerticesVector,
						tempIndicesVector);
					buildDrawTrianglesBuffer(tempVerticesVector, tempIndicesVector, null, NONE);

				case DRAW_ELLIPSE:
					var c = data.readDrawEllipse();
					var x = c.x;
					var y = c.y;
					var radiusX = c.width / 2.0;
					var radiusY = c.height / 2.0;

					var scaleX = graphics.__owner.scaleX;
					var scaleY = graphics.__owner.scaleY;

					PolygonFunctions.buildEllipseVerticesAndIndices(x, y, radiusX, radiusY, scaleX, scaleY, tempVerticesVector, tempIndicesVector);
					buildDrawTrianglesBuffer(tempVerticesVector, tempIndicesVector, null, NONE);

				case DRAW_ROUND_RECT:
					var c = data.readDrawRoundRect();
					var x = c.x;
					var y = c.y;
					var width = c.width;
					var height = c.height;
					var radiusX = c.ellipseWidth / 2.0;
					var radiusY = (c.ellipseHeight != null ? c.ellipseHeight : c.ellipseWidth) / 2.0;

					var scaleX = (hasScale9Grid
						&& c.x + radiusX <= scale9Grid.x
						&& c.x + c.width - radiusX >= scale9Grid.x + scale9Grid.width) ? 1.0 : graphics.__owner.scaleX;
					var scaleY = (hasScale9Grid
						&& c.y + radiusY <= scale9Grid.y
						&& c.y + c.height - radiusX >= scale9Grid.y + scale9Grid.height) ? 1.0 : graphics.__owner.scaleY;

					PolygonFunctions.buildRoundRectVerticesAndIndices(x, y, width, height, radiusX, radiusY, scaleX, scaleY, tempVerticesVector,
						tempIndicesVector);
					buildDrawTrianglesBuffer(tempVerticesVector, tempIndicesVector, null, NONE);

				case DRAW_RECT:
					if (bitmap != null || hasShaderFill)
					{
						var c = data.readDrawRect();

						tempVerticesVector.length = 8;
						tempVerticesVector[0] = c.x;
						tempVerticesVector[1] = c.y;
						tempVerticesVector[2] = c.x + c.width;
						tempVerticesVector[3] = c.y;
						tempVerticesVector[4] = c.x;
						tempVerticesVector[5] = c.y + c.height;
						tempVerticesVector[6] = c.x + c.width;
						tempVerticesVector[7] = c.y + c.height;
						tempIndicesVector.length = 6;
						tempIndicesVector[0] = 0;
						tempIndicesVector[1] = 1;
						tempIndicesVector[2] = 2;
						tempIndicesVector[3] = 1;
						tempIndicesVector[4] = 2;
						tempIndicesVector[5] = 3;

						buildDrawTrianglesBuffer(tempVerticesVector, tempIndicesVector, null, NONE);
					}

				case END_FILL:
					bitmap = null;
					bitmapMatrix = null;
					shaderInverse = null;
					hasShaderFill = false;

				default:
					data.skip(type);
			}
		}

		// TODO: Should we use static data specific to Context3DGraphics instead of each Graphics instance?

		if (quadBufferPosition > 0)
		{
			graphics.__quadBuffer.flushVertexBufferData();
		}

		if (triangleIndexBufferPosition > 0)
		{
			var buffer = graphics.__triangleIndexBuffer;

			if (buffer == null || triangleIndexBufferPosition > graphics.__triangleIndexBufferCount)
			{
				buffer = context.createIndexBuffer(triangleIndexBufferPosition, DYNAMIC_DRAW);
				graphics.__triangleIndexBuffer = buffer;
				graphics.__triangleIndexBufferCount = triangleIndexBufferPosition;
			}

			buffer.uploadFromTypedArray(graphics.__triangleIndexBufferData);
		}

		if (vertexBufferPosition > 0)
		{
			var buffer = graphics.__vertexBuffer;

			if (buffer == null || vertexBufferPosition > graphics.__vertexBufferCount)
			{
				buffer = context.createVertexBuffer(vertexBufferPosition, 4, DYNAMIC_DRAW);
				graphics.__vertexBuffer = buffer;
				graphics.__vertexBufferCount = vertexBufferPosition;
			}

			buffer.uploadFromTypedArray(graphics.__vertexBufferData);
		}

		if (vertexBufferPositionUVT > 0)
		{
			var buffer = graphics.__vertexBufferUVT;

			if (buffer == null || vertexBufferPositionUVT > graphics.__vertexBufferCountUVT)
			{
				buffer = context.createVertexBuffer(vertexBufferPositionUVT, 6, DYNAMIC_DRAW);
				graphics.__vertexBufferUVT = buffer;
				graphics.__vertexBufferCountUVT = vertexBufferPositionUVT;
			}

			buffer.uploadFromTypedArray(graphics.__vertexBufferDataUVT);
		}

		Rectangle.__pool.release(tileRect);
		Matrix.__pool.release(tileTransform);
	}

	private static function cleanupTempRects():Void
	{
		for (rect in tempRects)
		{
			Rectangle.__pool.release(rect);
		}
		for (rect in tempRectGroups)
		{
			Rectangle.__pool.release(rect);
		}
		#if haxe4
		tempRects.resize(0);
		tempRectGroups.resize(0);
		#else
		tempRects.splice(0, tempRects.length);
		tempRectGroups.splice(0, tempRectGroups.length);
		#end
	}

	private static function addTempRect(rect:Rectangle):Void
	{
		if (tempRects.length % RECTS_PER_GROUP == 0)
		{
			var group = Rectangle.__pool.get();
			group.copyFrom(rect);
			tempRectGroups.push(group);
		}
		else
		{
			tempRectGroups[tempRectGroups.length - 1].__expand(rect.x, rect.y, rect.width, rect.height);
		}
		tempRects.push(rect);
	}

	private static function intersectsTempRects(rect:Rectangle):Bool
	{
		for (i in 0...tempRectGroups.length)
		{
			if (!tempRectGroups[i].intersects(rect)) continue;

			var start = i * RECTS_PER_GROUP;
			var end = start + RECTS_PER_GROUP;
			if (end > tempRects.length) end = tempRects.length;

			for (j in start...end)
			{
				if (tempRects[j].intersects(rect))
				{
					return true;
				}
			}
		}
		return false;
	}

	private static function isCompatible(graphics:Graphics):Bool
	{
		#if (openfl_force_sw_graphics || force_sw_graphics)
		return false;
		#elseif (openfl_force_hw_graphics || force_hw_graphics)
		return true;
		#end

		if (graphics.__owner.__worldScale9Grid != null)
		{
			return false;
		}

		if (graphics.__isCompatible == null) graphics.__isCompatible = hasCompatibleCommands(graphics);
		return graphics.__isCompatible;
	}

	public static function isDrawnInHardware(graphics:Graphics):Bool
	{
		return !graphics.__managed && graphics.__owner.__renderTransform3D == null && isCompatible(graphics);
	}

	private static function hasCompatibleCommands(graphics:Graphics):Bool
	{
		var data = renderOrHitTestReader;
		data.reset();
		data.buffer = graphics.__commands;

		var hasColorFill = false, hasBitmapFill = false, hasShaderFill = false;

		// The rectangles of one fill cut each other out where they intersect, which only the
		// software renderers do. So remember the bounds of each one that drawRect() draws.
		// drawTriangles() and drawQuads() draw one shape over the other, any number of times,
		// and a shader can't be drawn in software at all
		cleanupTempRects();

		for (type in graphics.__commands.types)
		{
			switch (type)
			{
				case BEGIN_BITMAP_FILL:
					var c = data.readBeginBitmapFill();
					if (c.matrix != null)
					{
						data.destroy();
						cleanupTempRects();
						return false;
					}
					hasBitmapFill = true;
					hasColorFill = false;
					hasShaderFill = false;
					cleanupTempRects();

				case BEGIN_FILL:
					hasBitmapFill = false;
					hasColorFill = true;
					hasShaderFill = false;
					cleanupTempRects();
					data.skip(type);

				case BEGIN_SHADER_FILL:
					hasBitmapFill = false;
					hasColorFill = false;
					hasShaderFill = true;
					cleanupTempRects();
					data.skip(type);

				case DRAW_QUADS:
					if (hasColorFill || hasBitmapFill || hasShaderFill)
					{
						data.skip(type);
					}
					else
					{
						data.destroy();
						cleanupTempRects();
						return false;
					}

				case DRAW_RECT:
					var c = data.readDrawRect();
					var rect = Rectangle.__pool.get();
					rect.setTo(c.x, c.y, c.width, c.height);
					if (hasShaderFill)
					{
						Rectangle.__pool.release(rect);
					}
					else if ((hasColorFill || hasBitmapFill) && !intersectsTempRects(rect))
					{
						addTempRect(rect);
					}
					else
					{
						Rectangle.__pool.release(rect);
						data.destroy();
						cleanupTempRects();
						return false;
					}

				case DRAW_TRIANGLES:
					if (hasColorFill || hasBitmapFill || hasShaderFill)
					{
						data.skip(type);
					}
					else
					{
						data.destroy();
						cleanupTempRects();
						return false;
					}

				case LINE_STYLE:
					var c = data.readLineStyle();
					if (c.thickness != null)
					{
						data.destroy();
						cleanupTempRects();
						return false;
					}

				case END_FILL:
					hasBitmapFill = false;
					hasColorFill = false;
					hasShaderFill = false;
					cleanupTempRects();
					data.skip(type);

				case MOVE_TO:
					data.skip(type);

				case OVERRIDE_BLEND_MODE:
					data.skip(type);

				default:
					data.destroy();
					cleanupTempRects();
					return false;
			}
		}

		data.destroy();
		cleanupTempRects();
		return true;
	}

	public static function render(graphics:Graphics, renderer:OpenGLRenderer):Void
	{
		if (!graphics.__visible || graphics.__commands.length == 0)
		{
			// The bitmap of a text field is drawn without any commands
			if (!graphics.__managed) graphics.__disposeBitmap();
			return;
		}

		// Content drawn in 3D is rasterized and drawn as a plane, as Flash draws it
		if (!isDrawnInHardware(graphics))
		{
			graphics.__isDrawnInHardware = false;

			// if (graphics.__quadBuffer != null || graphics.__triangleIndexBuffer != null) {

			// TODO: Should this be kept?

			// graphics.__quadBuffer = null;
			// graphics.__triangleIndexBuffer = null;
			// graphics.__triangleIndexBufferData = null;
			// graphics.__vertexBuffer = null;
			// graphics.__vertexBufferData = null;
			// graphics.__vertexBufferDataUVT = null;
			// graphics.__vertexBufferUVT = null;

			// }

			renderer.__softwareRenderer.__pixelRatio = renderer.__pixelRatio;
			renderer.__softwareRenderer.__inDraw = renderer.__inDraw;

			var cacheTransform = renderer.__softwareRenderer.__worldTransform;

			// TODO: Embed high-DPI graphics logic in the software renderer?
			// TODO: Unify the software renderer matrix behavior?
			if (graphics.__owner.__drawableType == TEXT_FIELD #if (openfl_disable_hdpi || openfl_disable_hdpi_graphics) || true #end)
			{
				renderer.__softwareRenderer.__worldTransform = Matrix.__identity;
			}
			else
			{
				renderer.__softwareRenderer.__worldTransform = renderer.__worldTransform;
			}

			graphics.__renderIn3D = graphics.__owner.__renderTransform3D != null;

			// What is drawn into a bitmap may be shown at another place than on it
			if (renderer.__defaultRenderTarget == null && graphics.__owner.__drawableType != TEXT_FIELD)
			{
				shownOn.setTo(0, 0, renderer.__displayWidth + renderer.__offsetX * 2, renderer.__displayHeight + renderer.__offsetY * 2);
				graphics.__shownOn = shownOn;
			}

			ShaderStroke.context = renderer.__context3D;

			#if (js && html5)
			CanvasGraphics.render(graphics, cast renderer.__softwareRenderer);
			#elseif lime_cairo
			CairoGraphics.render(graphics, cast renderer.__softwareRenderer);
			#end

			ShaderStroke.context = null;
			graphics.__renderIn3D = false;
			graphics.__shownOn = null;
			renderer.__softwareRenderer.__worldTransform = cacheTransform;
		}
		else
		{
			// draw() on a BitmapData may have drawn the same commands in software. It gets its bitmap again the next time,
			// unless they have changed since.
			graphics.__isDrawnInHardware = true;
			if (graphics.__softwareDirty) graphics.__disposeBitmap();

			#if (openfl_disable_hdpi || openfl_disable_hdpi_graphics)
			var pixelRatio = 1;
			#else
			var pixelRatio = renderer.__pixelRatio;
			#end

			graphics.__update(renderer.__worldTransform, pixelRatio);

			var bounds = graphics.__bounds;

			var width = graphics.__width;
			var height = graphics.__height;

			if (bounds != null && width >= 1 && height >= 1)
			{
				// Buffers from before a context loss cannot be drawn or refilled
				var currentContext = renderer.__context3D;

				if ((graphics.__quadBuffer != null && graphics.__quadBuffer.context3D != currentContext)
					|| (graphics.__vertexBuffer != null && graphics.__vertexBuffer.__context != currentContext)
					|| (graphics.__vertexBufferUVT != null && graphics.__vertexBufferUVT.__context != currentContext))
				{
					graphics.__quadBuffer = null;
					graphics.__triangleIndexBuffer = null;
					graphics.__vertexBuffer = null;
					graphics.__vertexBufferUVT = null;
				}

				if (graphics.__hardwareDirty
					|| (graphics.__quadBuffer == null && graphics.__vertexBuffer == null && graphics.__vertexBufferUVT == null))
				{
					buildBuffer(graphics, renderer);
				}

				var scale9Grid:Rectangle = graphics.__owner.__scale9Grid;
				// no scale9Grid for masks
				// no scale9Grid for rotation 0.02 degrees or higher (less than 0.02 is allowed in flash)
				var hasScale9Grid = scale9Grid != null && !graphics.__owner.__isMask && graphics.__owner.__isUpright();
				if (!hasScale9Grid)
				{
					scale9Grid = null;
				}

				var data = renderOrHitTestReader;
				data.reset();
				data.buffer = graphics.__commands;

				var context = renderer.__context3D;
				var gl = context.gl;

				var matrix = Matrix.__pool.get();

				var shaderBuffer:ShaderBuffer = null;
				var bitmap:BitmapData = null;
				var bitmapMatrix:Matrix = null;
				var repeat = false;
				var smooth = false;
				var fill:Null<Int> = null;

				var positionX = 0.0;
				var positionY = 0.0;

				var quadBufferPosition = 0;
				var shaderBufferOffset = 0;
				var triangleIndexBufferPosition = 0;
				var vertexBufferPosition = 0;
				var vertexBufferPositionUVT = 0;

				inline function renderDrawTriangles(verticesLength:Int, indicesLength:Int, uvDataLength:Int, culling:TriangleCulling):Void
				{
					var hasShaderMatrix = shaderBuffer != null && bitmapMatrix != null && uvDataLength == 0;

					if (bitmap != null && uvDataLength == 0)
					{
						uvDataLength = verticesLength;
					}

					if (bitmap != null || shaderBuffer != null || (uvDataLength == 0 && fill != null))
					{
						var numVertices = Math.floor(verticesLength / 2);
						var length = indicesLength > 0 ? indicesLength : numVertices;

						var hasUVTData = uvDataLength >= (numVertices * 3);
						var vertLength = hasUVTData ? 4 : 2;
						var uvStride = hasUVTData ? 3 : 2;

						var dataPerVertex = vertLength + 2;
						var vertexBuffer = hasUVTData ? graphics.__vertexBufferUVT : graphics.__vertexBuffer;
						var bufferPosition = hasUVTData ? vertexBufferPositionUVT : vertexBufferPosition;

						var uMatrix = renderer.__getMatrix(graphics.__owner.__renderTransform, AUTO);
						var shader:Shader;

						if (shaderBuffer != null && !maskRender)
						{
							shader = renderer.__initShaderBuffer(shaderBuffer);

							renderer.__setShaderBuffer(shaderBuffer);
							renderer.applyMatrix(uMatrix);
							if (hasShaderMatrix) applyShaderBitmap(shaderBuffer, bitmap, renderer, repeat);
							else
								renderer.applyBitmapData(bitmap, false, repeat);
							renderer.applyAlpha(graphics.__owner.__worldAlpha);
							renderer.applyColorTransform(graphics.__owner.__worldColorTransform);
							renderer.__updateShaderBuffer(shaderBufferOffset);
						}
						else if (bitmap != null)
						{
							shader = maskRender ? renderer.__maskShader : renderer.__initGraphicsShader(null);
							renderer.setShader(shader);
							renderer.applyMatrix(uMatrix);
							renderer.applyBitmapData(bitmap, smooth, repeat);
							renderer.applyAlpha(graphics.__owner.__worldAlpha);
							renderer.applyColorTransform(graphics.__owner.__worldColorTransform);
							renderer.updateShader();
						}
						else
						{
							shader = maskRender ? renderer.__maskShader : renderer.__initGraphicsShader(null);
							renderer.setShader(shader);
							renderer.applyMatrix(uMatrix);
							renderer.applyBitmapData(blankBitmapData, true, repeat);
							#if lime
							var color:ARGB = (fill : ARGB);
							var worldColorTransform = graphics.__owner.__worldColorTransform;
							tempColorTransform.redMultiplier = worldColorTransform.redMultiplier;
							tempColorTransform.greenMultiplier = worldColorTransform.greenMultiplier;
							tempColorTransform.blueMultiplier = worldColorTransform.blueMultiplier;
							tempColorTransform.alphaMultiplier = worldColorTransform.alphaMultiplier;
							tempColorTransform.redOffset = color.r * worldColorTransform.redMultiplier + worldColorTransform.redOffset;
							tempColorTransform.greenOffset = color.g * worldColorTransform.greenMultiplier + worldColorTransform.greenOffset;
							tempColorTransform.blueOffset = color.b * worldColorTransform.blueMultiplier + worldColorTransform.blueOffset;
							// the bitmap is opaque already, and the alpha of the fill is applied below
							tempColorTransform.alphaOffset = worldColorTransform.alphaOffset;
							renderer.applyAlpha((color.a / 0xFF) * graphics.__owner.__worldAlpha);
							renderer.applyColorTransform(tempColorTransform);
							#else
							renderer.applyAlpha(graphics.__owner.__worldAlpha);
							renderer.applyColorTransform(graphics.__owner.__worldColorTransform);
							#end
							renderer.updateShader();
						}

						if (shader.__position != null) context.setVertexBufferAt(shader.__position.index, vertexBuffer, bufferPosition,
							hasUVTData ? FLOAT_4 : FLOAT_2);
						if (shader.__textureCoord != null) context.setVertexBufferAt(shader.__textureCoord.index, vertexBuffer, bufferPosition + vertLength,
							FLOAT_2);

						switch (culling)
						{
							case POSITIVE:
								context.setCulling(FRONT);

							case NEGATIVE:
								context.setCulling(BACK);

							case NONE:
								context.setCulling(NONE);

							default:
						}

						context.__drawTriangles(0, length);

						shaderBufferOffset += length;
						if (hasUVTData)
						{
							vertexBufferPositionUVT += (dataPerVertex * length);
						}
						else
						{
							vertexBufferPosition += (dataPerVertex * length);
						}

						// This code is here because other draw calls are not aware (currently) of the culling type and just generally expect it to use
						// back face culling by default
						switch (culling)
						{
							case POSITIVE, NONE:
								context.setCulling(BACK);

							default:
						}

						#if gl_stats
						Context3DStats.incrementDrawCall(DrawCallContext.STAGE);
						#end

						renderer.__clearShader();
					}
				}

				for (type in graphics.__commands.types)
				{
					switch (type)
					{
						case BEGIN_BITMAP_FILL:
							var c = data.readBeginBitmapFill();
							bitmap = c.bitmap;
							bitmapMatrix = c.matrix;
							repeat = c.repeat;
							smooth = c.smooth;
							shaderBuffer = null;
							fill = null;

						case BEGIN_GRADIENT_FILL:
							// not implemented yet, but we don't want to keep
							// the previous fill either.
							data.skip(type);

							fill = 0x00000000;
							shaderBuffer = null;
							bitmap = null;
							bitmapMatrix = null;

						case BEGIN_FILL:
							var c = data.readBeginFill();
							var color = Std.int(c.color);
							var alpha = Std.int(c.alpha * 0xFF);

							fill = (color & 0xFFFFFF) | (alpha << 24);
							shaderBuffer = null;
							bitmap = null;
							bitmapMatrix = null;

						case BEGIN_SHADER_FILL:
							var c = data.readBeginShaderFill();
							shaderBuffer = c.shaderBuffer;
							shaderBufferOffset = 0;

							if (shaderBuffer == null || shaderBuffer.shader == null || shaderBuffer.shader.__bitmap == null)
							{
								bitmap = null;
							}
							else
							{
								bitmap = shaderBuffer.shader.__bitmap.input;
							}

							fill = null;
							bitmapMatrix = c.matrix;

						case DRAW_QUADS:
							if (bitmap == null && shaderBuffer == null && fill == null)
							{
								data.skip(type);
							}
							else
							{
								var c = data.readDrawQuads();
								var rects = c.rects;
								var indices = c.indices;
								var transforms = c.transforms;

								#if cpp
								var rects:Array<Float> = rects == null ? null : untyped (rects).__array;
								var indices:Array<Int> = indices == null ? null : untyped (indices).__array;
								var transforms:Array<Float> = transforms == null ? null : untyped (transforms).__array;
								#end

								var hasIndices = (indices != null);
								var length = hasIndices ? indices.length : Math.floor(rects.length / 4);

								var uMatrix = renderer.__getMatrix(graphics.__owner.__renderTransform, AUTO);
								var shader:Shader;

								if (shaderBuffer != null && !maskRender)
								{
									shader = renderer.__initShaderBuffer(shaderBuffer);

									renderer.__setShaderBuffer(shaderBuffer);
									renderer.applyMatrix(uMatrix);
									if (bitmapMatrix != null) applyShaderBitmap(shaderBuffer, bitmap, renderer, repeat);
									else
										renderer.applyBitmapData(bitmap, false /* ignored */, repeat);
									renderer.applyAlpha(graphics.__owner.__worldAlpha);
									renderer.applyColorTransform(graphics.__owner.__worldColorTransform);
									// renderer.__updateShaderBuffer ();
								}
								else if (bitmap != null)
								{
									shader = maskRender ? renderer.__maskShader : renderer.__initGraphicsShader(null);
									renderer.setShader(shader);
									renderer.applyMatrix(uMatrix);
									renderer.applyBitmapData(bitmap, smooth, repeat);
									renderer.applyAlpha(graphics.__owner.__worldAlpha);
									renderer.applyColorTransform(graphics.__owner.__worldColorTransform);
									renderer.updateShader();
								}
								else
								{
									shader = maskRender ? renderer.__maskShader : renderer.__initGraphicsShader(null);
									renderer.setShader(shader);
									renderer.applyMatrix(uMatrix);
									renderer.applyBitmapData(blankBitmapData, true, repeat);
									#if lime
									var color:ARGB = (fill : ARGB);
									var worldColorTransform = graphics.__owner.__worldColorTransform;
									tempColorTransform.redMultiplier = worldColorTransform.redMultiplier;
									tempColorTransform.greenMultiplier = worldColorTransform.greenMultiplier;
									tempColorTransform.blueMultiplier = worldColorTransform.blueMultiplier;
									tempColorTransform.alphaMultiplier = worldColorTransform.alphaMultiplier;
									tempColorTransform.redOffset = color.r * worldColorTransform.redMultiplier + worldColorTransform.redOffset;
									tempColorTransform.greenOffset = color.g * worldColorTransform.greenMultiplier + worldColorTransform.greenOffset;
									tempColorTransform.blueOffset = color.b * worldColorTransform.blueMultiplier + worldColorTransform.blueOffset;
									// the bitmap is opaque already, and the alpha of the fill is applied below
									tempColorTransform.alphaOffset = worldColorTransform.alphaOffset;
									renderer.applyAlpha((color.a / 0xFF) * graphics.__owner.__worldAlpha);
									renderer.applyColorTransform(tempColorTransform);
									#else
									renderer.applyAlpha(graphics.__owner.__worldAlpha);
									renderer.applyColorTransform(graphics.__owner.__worldColorTransform);
									#end
									renderer.updateShader();
								}

								var end = quadBufferPosition + length;

								while (quadBufferPosition < end)
								{
									length = Std.int(Math.min(end - quadBufferPosition, context.__quadIndexBufferElements));
									if (length <= 0) break;

									if (shaderBuffer != null && !maskRender)
									{
										renderer.__updateShaderBuffer(shaderBufferOffset);
									}

									if (shader.__position != null) context.setVertexBufferAt(shader.__position.index, graphics.__quadBuffer.vertexBuffer,
										quadBufferPosition * 16, FLOAT_2);
									if (shader.__textureCoord != null) context.setVertexBufferAt(shader.__textureCoord.index,
										graphics.__quadBuffer.vertexBuffer, (quadBufferPosition * 16) + 2, FLOAT_2);

									context.drawTriangles(context.__quadIndexBuffer, 0, length * 2);

									shaderBufferOffset += length * 4;
									quadBufferPosition += length;
								}

								#if gl_stats
								Context3DStats.incrementDrawCall(DrawCallContext.STAGE);
								#end

								renderer.__clearShader();
							}
						case DRAW_CIRCLE:
							var c = data.readDrawCircle();
							var radius = c.radius;

							var numVertices = PolygonFunctions.getEllipseNumVertices(radius, radius);
							renderDrawTriangles(numVertices * 2, (numVertices - 2) * 3, 0, NONE);

						case DRAW_ELLIPSE:
							var c = data.readDrawEllipse();
							var radiusX = c.width / 2.0;
							var radiusY = c.height / 2.0;

							var scaleX = graphics.__owner.scaleX;
							var scaleY = graphics.__owner.scaleY;

							var numVertices = PolygonFunctions.getEllipseNumVertices(radiusX * scaleX, radiusY * scaleY);
							renderDrawTriangles(numVertices * 2, (numVertices - 2) * 3, 0, NONE);

						case DRAW_ROUND_RECT:
							var c = data.readDrawRoundRect();
							var radiusX = c.ellipseWidth / 2.0;
							var radiusY = (c.ellipseHeight != null ? c.ellipseHeight : c.ellipseWidth) / 2.0;

							var scaleX = (hasScale9Grid
								&& c.x + radiusX <= scale9Grid.x
								&& c.x + c.width - radiusX >= scale9Grid.x + scale9Grid.width) ? 1.0 : graphics.__owner.scaleX;
							var scaleY = (hasScale9Grid
								&& c.y + radiusY <= scale9Grid.y
								&& c.y + c.height - radiusX >= scale9Grid.y + scale9Grid.height) ? 1.0 : graphics.__owner.scaleY;

							var numVertices = PolygonFunctions.getRoundRectNumVertices(radiusX * scaleX, radiusY * scaleY);
							renderDrawTriangles(numVertices * 2, (numVertices - 2) * 3, 0, NONE);

						case DRAW_RECT:
							var c = data.readDrawRect();

							if (bitmap != null || shaderBuffer != null)
							{
								renderDrawTriangles(8, 6, 0, NONE);
							}
							else if (fill != null)
							{
								var x = c.x;
								var y = c.y;
								var width = c.width;
								var height = c.height;

								if (hasScale9Grid)
								{
									var scaledLeft = toScale9Position(c.x - bounds.x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width,
										graphics.__owner.scaleX);
									var scaledTop = toScale9Position(c.y - bounds.y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height,
										graphics.__owner.scaleY);
									var scaledRight = toScale9Position(c.x + c.width - bounds.x, scale9Grid.x - bounds.x, scale9Grid.width, bounds.width,
										graphics.__owner.scaleX);
									var scaledBottom = toScale9Position(c.y + c.height - bounds.y, scale9Grid.y - bounds.y, scale9Grid.height, bounds.height,
										graphics.__owner.scaleY);

									x = bounds.x + (scaledLeft / Math.abs(graphics.__owner.scaleX));
									y = bounds.y + (scaledTop / Math.abs(graphics.__owner.scaleY));
									width = (scaledRight - scaledLeft) / Math.abs(graphics.__owner.scaleX);
									height = (scaledBottom - scaledTop) / Math.abs(graphics.__owner.scaleY);
								}

								matrix.identity();
								matrix.scale(width, height);
								matrix.tx = x;
								matrix.ty = y;
								matrix.concat(graphics.__owner.__renderTransform);

								var shader = maskRender ? renderer.__maskShader : renderer.__initGraphicsShader(null);
								renderer.setShader(shader);
								renderer.applyMatrix(renderer.__getMatrix(matrix, AUTO));
								renderer.applyBitmapData(blankBitmapData, true, repeat);
								#if lime
								var color:ARGB = (fill : ARGB);
								var worldColorTransform = graphics.__owner.__worldColorTransform;
								tempColorTransform.redMultiplier = worldColorTransform.redMultiplier;
								tempColorTransform.greenMultiplier = worldColorTransform.greenMultiplier;
								tempColorTransform.blueMultiplier = worldColorTransform.blueMultiplier;
								tempColorTransform.alphaMultiplier = worldColorTransform.alphaMultiplier;
								tempColorTransform.redOffset = color.r * worldColorTransform.redMultiplier + worldColorTransform.redOffset;
								tempColorTransform.greenOffset = color.g * worldColorTransform.greenMultiplier + worldColorTransform.greenOffset;
								tempColorTransform.blueOffset = color.b * worldColorTransform.blueMultiplier + worldColorTransform.blueOffset;
								// the bitmap is opaque already, and the alpha of the fill is applied below
								tempColorTransform.alphaOffset = worldColorTransform.alphaOffset;
								renderer.applyAlpha((color.a / 0xFF) * graphics.__owner.__worldAlpha);
								renderer.applyColorTransform(tempColorTransform);
								#else
								renderer.applyAlpha(graphics.__owner.__worldAlpha);
								renderer.applyColorTransform(graphics.__owner.__worldColorTransform);
								#end
								renderer.updateShader();

								var vertexBuffer = blankBitmapData.getVertexBuffer(context);
								if (shader.__position != null) context.setVertexBufferAt(shader.__position.index, vertexBuffer, 0, FLOAT_3);
								if (shader.__textureCoord != null) context.setVertexBufferAt(shader.__textureCoord.index, vertexBuffer, 3, FLOAT_2);
								var indexBuffer = blankBitmapData.getIndexBuffer(context);
								context.drawTriangles(indexBuffer);

								shaderBufferOffset += 4;

								#if gl_stats
								Context3DStats.incrementDrawCall(DrawCallContext.STAGE);
								#end

								renderer.__clearShader();
							}

						case DRAW_TRIANGLES:
							var c = data.readDrawTriangles();
							var vertices = c.vertices;
							var indices = c.indices;
							var uvtData = c.uvtData;
							var culling = c.culling;

							renderDrawTriangles(vertices.length, indices != null ? indices.length : 0, uvtData != null ? uvtData.length : 0, culling);

						case END_FILL:
							bitmap = null;
							bitmapMatrix = null;
							fill = null;
							shaderBuffer = null;
							data.skip(type);
							context.setCulling(NONE);

						case MOVE_TO:
							var c = data.readMoveTo();
							positionX = c.x;
							positionY = c.y;

						case OVERRIDE_BLEND_MODE:
							var c = data.readOverrideBlendMode();
							renderer.__setBlendMode(c.blendMode);

						default:
							data.skip(type);
					}
				}

				Matrix.__pool.release(matrix);
			}

			graphics.__dirty = false;
		}
		graphics.__hardwareDirty = false;
	}

	public static function renderMask(graphics:Graphics, renderer:OpenGLRenderer):Void
	{
		// The letters of a text field are not in its commands
		if (graphics.__owner.__drawableType == TEXT_FIELD)
		{
			maskRender = true;
			render(graphics, renderer);
			maskRender = false;
			return;
		}

		// Like in Flash, a mask goes by the shape of its fills, however clear they are, and not by its lines
		var commands = graphics.__commands;
		var visible = graphics.__visible;

		if (graphics.__maskCommands == null)
		{
			graphics.__maskCommands = new DrawCommandBuffer();
			graphics.__maskCommands.appendShape(commands);
		}

		graphics.__setDrawnAsMask(true);
		graphics.__commands = graphics.__maskCommands;
		graphics.__visible = true;

		maskRender = true;
		render(graphics, renderer);
		maskRender = false;

		graphics.__commands = commands;
		graphics.__visible = visible;
	}

	private static function resizeIndexBuffer(graphics:Graphics, isQuad:Bool, length:Int):Void
	{
		if (isQuad) return;

		var buffer = (isQuad ? null /*graphics.__quadIndexBufferData*/ : graphics.__triangleIndexBufferData);
		var position = 0, newBuffer = null;

		#if lime
		if (buffer == null)
		{
			newBuffer = new UInt16Array(length);
		}
		else if (length > buffer.length)
		{
			newBuffer = new UInt16Array(length);
			newBuffer.set(buffer);
			position = buffer.length;
		}
		#end

		if (newBuffer != null)
		{
			if (isQuad)
			{
				// var vertexIndex = Std.int (position * (4 / 6));

				// while (position < length) {

				// 	newBuffer[position] = vertexIndex;
				// 	newBuffer[position + 1] = vertexIndex + 1;
				// 	newBuffer[position + 2] = vertexIndex + 2;
				// 	newBuffer[position + 3] = vertexIndex + 2;
				// 	newBuffer[position + 4] = vertexIndex + 1;
				// 	newBuffer[position + 5] = vertexIndex + 3;
				// 	position += 6;
				// 	vertexIndex += 4;

				// }

				// graphics.__quadIndexBufferData = newBuffer;
			}
			else
			{
				graphics.__triangleIndexBufferData = newBuffer;
			}
		}
	}

	private static function resizeVertexBuffer(graphics:Graphics, hasUVTData:Bool, length:Int):Void
	{
		var buffer = (hasUVTData ? graphics.__vertexBufferDataUVT : graphics.__vertexBufferData);
		var newBuffer:Float32Array = null;

		#if lime
		if (buffer == null)
		{
			newBuffer = new Float32Array(length);
		}
		else if (length > buffer.length)
		{
			newBuffer = new Float32Array(length);
			newBuffer.set(buffer);
		}
		#end

		if (newBuffer != null)
		{
			hasUVTData ? graphics.__vertexBufferDataUVT = newBuffer : graphics.__vertexBufferData = newBuffer;
		}
	}

	/**
		The bitmap whose pixels a shader's coordinates are measured in where its
		fill has a matrix: the bitmap of the fill, or else the first input, as
		for a line. It is null for a shader that has none.
	**/
	private static function getShaderBitmap(shaderBuffer:ShaderBuffer, bitmap:BitmapData):BitmapData
	{
		return bitmap == null && shaderBuffer.inputCount > 0 ? shaderBuffer.inputs[0] : bitmap;
	}

	/**
		Tells the shader the size that its coordinates were divided by.
	**/
	private static function applyShaderBitmap(shaderBuffer:ShaderBuffer, bitmap:BitmapData, renderer:OpenGLRenderer, repeat:Bool):Void
	{
		bitmap = getShaderBitmap(shaderBuffer, bitmap);

		if (bitmap != null)
		{
			renderer.applyBitmapData(bitmap, false, repeat);
		}
		else
		{
			shaderBuffer.addFloatOverride("openfl_TextureSize", [1, 1]);
		}
	}

	private static function populateShaderUvtVector(vertices:Vector<Float>, inverse:Matrix, bitmap:BitmapData, result:Vector<Float>):Void
	{
		var width = bitmap != null ? bitmap.width : 1;
		var height = bitmap != null ? bitmap.height : 1;
		var length = vertices.length;
		result.length = length;

		var i = 0;
		while (i + 1 < length)
		{
			result[i] = inverse.__transformX(vertices[i], vertices[i + 1]) / width;
			result[i + 1] = inverse.__transformY(vertices[i], vertices[i + 1]) / height;
			i += 2;
		}
	}

	private static function populateUvtVector(vertices:Vector<Float>, bitmap:BitmapData, result:Vector<Float>):Void
	{
		var minX = vertices[0];
		var maxX = minX;
		var minY = vertices[1];
		var maxY = minY;
		var i = 2;
		var length = vertices.length;
		while (i < length)
		{
			var x = vertices[i];
			if (minX > x)
			{
				minX = x;
			}
			else if (maxX < x)
			{
				maxX = x;
			}
			var y = vertices[i + 1];
			if (minY > y)
			{
				minY = y;
			}
			else if (maxY < y)
			{
				maxY = y;
			}
			i += 2;
		}
		var trianglesWidth = maxX - minX;
		var trianglesHeight = maxY - minY;
		result.length = length;
		i = 0;
		while (i < length)
		{
			result[i] = trianglesWidth * (vertices[i] / trianglesWidth) / bitmap.width;
			result[i + 1] = trianglesHeight * (vertices[i + 1] / trianglesHeight) / bitmap.height;
			i += 2;
		}
	}

	private static function toScale9Position(pos:Float, scale9Start:Float, scale9Center:Float, unscaledSize:Float, scale:Float):Float
	{
		if (scale == 0.0)
		{
			// doesn't render at all if scale is zero
			return 0.0;
		}

		if (scale < 0.0)
		{
			// work with positive coordinates only
			// it will get flipped later for rendering
			scale = -scale;
		}

		var scale9End = unscaledSize - scale9Center - scale9Start;
		var size = unscaledSize * scale;
		var center = size - scale9Start - scale9End;
		if (pos <= scale9Start)
		{
			// start region
			if (center < 0.0)
			{
				return pos * (scale9Start + scale9End + center) / (scale9Start + scale9End);
			}
			return pos;
		}
		if (pos >= (scale9Start + scale9Center))
		{
			// end region
			if (center < 0.0)
			{
				return (scale9Start + (pos - scale9Start - scale9Center)) * (scale9Start + scale9End + center) / (scale9Start + scale9End);
			}
			return scale9Start + center + (pos - scale9Start - scale9Center);
		}
		// center region
		if (center < 0.0)
		{
			return scale9Start * (scale9Start + scale9End + center) / (scale9Start + scale9End);
		}
		return scale9Start + center * (pos - scale9Start) / scale9Center;
	}
}

// =============================================================================
//
//  PolygonFunctions derived from Starling Framework
//  Copyright Gamua GmbH. All Rights Reserved.
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  1. Redistributions of source code must retain the above copyright notice, this
//     list of conditions and the following disclaimer.
//  2. Redistributions in binary form must reproduce the above copyright notice,
//     this list of conditions and the following disclaimer in the documentation
//     and/or other materials provided with the distribution.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
//  ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
//  WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
//  DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
//  ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
//  (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
//  LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
//  ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
//  (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
//  SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// =============================================================================

@:dox(hide) private class PolygonFunctions
{
	public static inline function getEllipseNumVertices(radiusX:Float, radiusY:Float):Int
	{
		var numVertices = Std.int(Math.PI * (radiusX + radiusY) / 4.0);
		if (numVertices < 6)
		{
			numVertices = 6;
		}
		return numVertices;
	}

	public static function buildEllipseVerticesAndIndices(x:Float, y:Float, radiusX:Float, radiusY:Float, scaleX:Float, scaleY:Float, vertices:Vector<Float>,
			indices:Vector<Int>):Void
	{
		var numVertices = getEllipseNumVertices(radiusX * scaleX, radiusY * scaleY);

		var angleDelta:Float = 2.0 * Math.PI / numVertices;
		var angle:Float = 0.0;

		vertices.length = numVertices * 2;
		for (i in 0...numVertices)
		{
			vertices[i * 2] = Math.cos(angle) * radiusX + x + radiusX;
			vertices[i * 2 + 1] = Math.sin(angle) * radiusY + y + radiusY;
			angle += angleDelta;
		}

		indices.length = (numVertices - 2) * 3;
		var from:Int = 0;
		var to:Int = numVertices - 2;
		for (i in from...to)
		{
			indices[i * 3] = 0;
			indices[i * 3 + 1] = i + 1;
			indices[i * 3 + 2] = i + 2;
		}
	}

	public static inline function getRoundRectNumVertices(radiusX:Float, radiusY:Float):Int
	{
		var numVerticesPerCorner = Math.ceil(Math.PI * (radiusX + radiusY) / 8.0);
		if (numVerticesPerCorner < 3)
		{
			numVerticesPerCorner = 3;
		}
		return numVerticesPerCorner * 4;
	}

	public static function buildRoundRectVerticesAndIndices(x:Float, y:Float, width:Float, height:Float, radiusX:Float, radiusY:Float, scaleX:Float,
			scaleY:Float, vertices:Vector<Float>, indices:Vector<Int>):Void
	{
		var numVertices = getRoundRectNumVertices(radiusX * scaleX, radiusY * scaleY);
		var verticesPerCorner = Std.int(numVertices / 4);

		var angleDelta:Float = (Math.PI / 2.0) / (verticesPerCorner - 1);
		var angle:Float = 0.0;
		var offsetX:Float = width - radiusX - radiusX;
		var offsetY:Float = height - radiusY - radiusY;
		var horizontal = true;

		vertices.length = numVertices * 2;
		var j = 0;
		var len = verticesPerCorner;
		for (i in 0...4)
		{
			while (j < len)
			{
				vertices[j * 2] = offsetX + Math.cos(angle) * radiusX + x + radiusX;
				vertices[j * 2 + 1] = offsetY + Math.sin(angle) * radiusY + y + radiusY;
				angle += angleDelta;
				j++;
			}
			angle -= angleDelta;
			if (horizontal)
			{
				if (offsetX == 0.0)
				{
					offsetX = width - radiusX - radiusX;
				}
				else
				{
					offsetX = 0.0;
				}
			}
			else
			{
				if (offsetY == 0.0)
				{
					offsetY = height - radiusY - radiusY;
				}
				else
				{
					offsetY = 0.0;
				}
			}
			horizontal = !horizontal;
			len += verticesPerCorner;
		}

		indices.length = (numVertices - 2) * 3;
		var from:Int = 0;
		var to:Int = numVertices - 2;
		for (i in from...to)
		{
			indices[i * 3] = 0;
			indices[i * 3 + 1] = i + 1;
			indices[i * 3 + 2] = i + 2;
		}
	}
}
#end
