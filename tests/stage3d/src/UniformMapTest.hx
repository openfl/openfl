package;

#if !flash
import openfl.display3D.Program3D;
#end
import utest.Assert;
import utest.Test;

/**
	Which constants of an AGAL program go to OpenGL again after a change.
**/
class UniformMapTest extends Test
{
	#if !flash
	private function check(map:UniformMap, flushed:Array<String>, start:Int, count:Int, expected:Array<String>):Void
	{
		while (flushed.length > 0) flushed.pop();
		map.markDirty(start, count);
		map.flush();
		Assert.same(expected, flushed, null, 'registers $start to ${start + count - 1}');
	}

	public function test_markDirty()
	{
		var flushed:Array<String> = [];
		var map = new UniformMap([
			new NotedUniform("vc8", 8, 1, flushed),
			new NotedUniform("vc0", 0, 4, flushed),
			new NotedUniform("vc4", 4, 1, flushed)
		]);
		map.flush();
		Assert.same(["vc0", "vc4", "vc8"], flushed);

		check(map, flushed, 0, 4, ["vc0"]);
		check(map, flushed, 3, 1, ["vc0"]);
		check(map, flushed, 3, 2, ["vc0", "vc4"]);
		check(map, flushed, 5, 3, []);
		check(map, flushed, 5, 4, ["vc8"]);
		check(map, flushed, 9, 100, []);
		check(map, flushed, 0, 0, []);
	}

	// An array has the room for all constants behind its first one, where the program may read some by themselves
	public function test_markDirtyInsideAnArray()
	{
		var flushed:Array<String> = [];
		var map = new UniformMap([
			new NotedUniform("vc4", 4, 128, flushed),
			new NotedUniform("vc6", 6, 1, flushed),
			new NotedUniform("vc0", 0, 4, flushed)
		]);
		map.flush();

		check(map, flushed, 0, 10, ["vc0", "vc4", "vc6"]);
		check(map, flushed, 4, 4, ["vc4", "vc6"]);
		check(map, flushed, 6, 1, ["vc4", "vc6"]);
		check(map, flushed, 7, 1, ["vc4"]);
	}
	#else
	@Ignored
	public function test_markDirty() {}
	#end
}

#if !flash
private class NotedUniform extends Uniform
{
	private var flushed:Array<String>;

	public function new(name:String, regIndex:Int, regCount:Int, flushed:Array<String>)
	{
		super(null);
		this.name = name;
		this.regIndex = regIndex;
		this.regCount = regCount;
		this.flushed = flushed;
	}

	public override function flush():Void
	{
		flushed.push(name);
	}
}
#end
