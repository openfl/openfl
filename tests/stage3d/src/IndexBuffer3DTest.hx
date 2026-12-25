package;

import openfl.display3D.IndexBuffer3D;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Test;
import Stage3DTest;

@:access(openfl.display3D.Context3D)
@:access(openfl.display3D.IndexBuffer3D)
#if integration
@:depends(Stage3DTest)
#end
class IndexBuffer3DTest extends Test
{
	#if !integration
	@Ignored
	#end
	public function test_dispose()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var indexBuffer = context3D.createIndexBuffer(1);
			var exists = indexBuffer.dispose;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_uploadFromByteArray()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var indexBuffer = context3D.createIndexBuffer(1);
			var exists = indexBuffer.uploadFromByteArray;

			Assert.notNull(exists);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_uploadFromTypedArray()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var indexBuffer = context3D.createIndexBuffer(1);
			indexBuffer.uploadFromTypedArray(null);
		}
		#end
	}

	#if !integration
	@Ignored
	#end
	public function test_uploadFromVector()
	{
		// TODO: Confirm functionality
		// TODO: Isolate so integration is not needed

		#if integration
		var context3D = Stage3DTest.__getContext3D();

		if (context3D != null)
		{
			var indexBuffer = context3D.createIndexBuffer(1);
			var exists = indexBuffer.uploadFromVector;

			Assert.notNull(exists);
		}
		#end
	}

	#if !flash
	// A new buffer has no data store until its first upload, even when that upload fills it
	public function test_uploadFillsANewBuffer()
	{
		var stage = Lib.current.stage;
		var context3D = (stage != null) ? stage.context3D : null;

		if (context3D == null)
		{
			Assert.pass();
			return;
		}

		var gl = context3D.gl;
		var memoryUsage = context3D.totalGPUMemory;
		var buffer = context3D.createIndexBuffer(3);
		Assert.equals(memoryUsage + 6, context3D.totalGPUMemory);

		buffer.uploadFromVector(Vector.ofArray(([0, 1, 2] : Array<UInt>)), 0, 3);
		context3D.__bindGLElementArrayBuffer(buffer.__id);
		Assert.equals(6, gl.getBufferParameter(gl.ELEMENT_ARRAY_BUFFER, gl.BUFFER_SIZE));

		buffer.uploadFromVector(Vector.ofArray(([2, 1, 0] : Array<UInt>)), 0, 3);
		context3D.__bindGLElementArrayBuffer(buffer.__id);
		Assert.equals(6, gl.getBufferParameter(gl.ELEMENT_ARRAY_BUFFER, gl.BUFFER_SIZE));
		Assert.equals(memoryUsage + 6, context3D.totalGPUMemory);

		buffer.dispose();
		Assert.equals(memoryUsage, context3D.totalGPUMemory);
	}

	// The buffer has its whole size from the first part on, and other parts do not give it a new data store
	public function test_uploadPartOfANewBuffer()
	{
		var stage = Lib.current.stage;
		var context3D = (stage != null) ? stage.context3D : null;

		if (context3D == null)
		{
			Assert.pass();
			return;
		}

		var gl = context3D.gl;
		var buffer = context3D.createIndexBuffer(4);
		// One may be left from a question about what this OpenGL does not know
		gl.getError();

		function size():Int
		{
			context3D.__bindGLElementArrayBuffer(buffer.__id);
			return gl.getBufferParameter(gl.ELEMENT_ARRAY_BUFFER, gl.BUFFER_SIZE);
		}

		buffer.uploadFromArray([1], 2, 1);
		Assert.equals(8, size());
		buffer.uploadFromArray([1, 2], 0, 2);
		Assert.equals(8, size());
		buffer.uploadFromArray([1, 2, 3, 0], 0, 4);
		Assert.equals(8, size());

		// A shorter typed array gives it a smaller one, until the next part
		buffer.uploadFromTypedArray(new lime.utils.UInt16Array([0, 1]));
		Assert.equals(4, size());
		buffer.uploadFromArray([1], 3, 1);
		Assert.equals(8, size());

		// More indices than it was created for give it a larger one. AIR does not take them (error 3669).
		buffer.uploadFromArray([0, 1, 2, 2, 1, 3], 0, 6);
		Assert.equals(12, size());
		buffer.uploadFromArray([1], 3, 1);
		Assert.equals(12, size());
		Assert.equals(0, gl.getError());

		buffer.dispose();
	}
	#end
}
