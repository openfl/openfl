package openfl.display._internal;

#if !flash
import openfl.geom.Point;
import openfl.Vector;

/**
	The noise that Flash draws in `BitmapData.perlinNoise()`. It is the one of
	the `feTurbulence` filter in the SVG specification.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class PerlinNoise
{
	// Later octaves change no color, and their coordinates get too large to be exact
	private static inline var MAX_OCTAVES:Int = 24;

	private var gradientsX:Vector<Float>;
	private var gradientsY:Vector<Float>;
	private var lattice:Vector<Int>;

	// For each octave and column (or row): the two cells beside it, the distance to the first one and the weight of the second
	private var columnCells:Vector<Int>;
	private var columnDistances:Vector<Float>;
	private var columnWeights:Vector<Float>;
	private var rowCells:Vector<Int>;
	private var rowDistances:Vector<Float>;
	private var rowWeights:Vector<Float>;

	private var octaves:Int;
	private var fractal:Bool;
	private var width:Int;
	private var height:Int;

	public function new(randomSeed:Int, octaves:UInt, fractal:Bool)
	{
		var count:Int = octaves;
		this.octaves = count < 0 || count > MAX_OCTAVES ? MAX_OCTAVES : count;
		this.fractal = fractal;

		var seed = firstSeed(randomSeed);

		gradientsX = new Vector<Float>(1024, true);
		gradientsY = new Vector<Float>(1024, true);
		lattice = new Vector<Int>(256, true);

		for (i in 0...1024)
		{
			seed = nextSeed(seed);
			var x = ((seed & 511) - 256) / 256;
			seed = nextSeed(seed);
			var y = ((seed & 511) - 256) / 256;
			var length = Math.sqrt(x * x + y * y);
			gradientsX[i] = length == 0 ? 0 : x / length;
			gradientsY[i] = length == 0 ? 0 : y / length;
		}

		for (i in 0...256)
		{
			lattice[i] = i;
		}

		var i = 255;
		while (i > 0)
		{
			seed = nextSeed(seed);
			var other = seed & 255;
			var cell = lattice[i];
			lattice[i] = lattice[other];
			lattice[other] = cell;
			i--;
		}
	}

	/**
		The number that Flash starts its random numbers with for this seed.
	**/
	public static function firstSeed(randomSeed:Int):Int
	{
		if (randomSeed <= 0) return 1 - (randomSeed % 2147483646);
		return randomSeed == 2147483647 ? 2147483646 : randomSeed;
	}

	/**
		The random number after this one: 16807 times as much, modulo 2147483647.
	**/
	public static inline function nextSeed(seed:Int):Int
	{
		var part = Std.int(seed / 127773);
		var next = 16807 * (seed - part * 127773) - 2836 * part;
		return next <= 0 ? next + 2147483647 : next;
	}

	/**
		Sets the size of the image and of the noise in it, before `getColor()`.
	**/
	public function setSize(width:Int, height:Int, baseX:Float, baseY:Float, stitch:Bool, offsets:Array<Point>):Void
	{
		this.width = width;
		this.height = height;

		var length = octaves * width;
		columnCells = new Vector<Int>(length * 2, true);
		columnDistances = new Vector<Float>(length, true);
		columnWeights = new Vector<Float>(length, true);
		setCells(width, baseX, stitch, offsets, false, columnCells, columnDistances, columnWeights);

		length = octaves * height;
		rowCells = new Vector<Int>(length * 2, true);
		rowDistances = new Vector<Float>(length, true);
		rowWeights = new Vector<Float>(length, true);
		setCells(height, baseY, stitch, offsets, true, rowCells, rowDistances, rowWeights);
	}

	/**
		The value of one of the four channels, from 0 to 255.
	**/
	public function getColor(channel:Int, x:Int, y:Int):Int
	{
		var sum = 0.0;
		var part = 1.0;
		var gradients = channel * 256;

		for (octave in 0...octaves)
		{
			var column = octave * width + x;
			var row = octave * height + y;
			var left = lattice[columnCells[column * 2]];
			var right = lattice[columnCells[column * 2 + 1]];
			var top = rowCells[row * 2];
			var bottom = rowCells[row * 2 + 1];
			var distanceX = columnDistances[column];
			var distanceY = rowDistances[row];
			var weight = columnWeights[column];

			var gradient = gradients + lattice[(left + top) & 255];
			var first = distanceX * gradientsX[gradient] + distanceY * gradientsY[gradient];
			gradient = gradients + lattice[(right + top) & 255];
			var second = (distanceX - 1) * gradientsX[gradient] + distanceY * gradientsY[gradient];
			var upper = first + weight * (second - first);

			gradient = gradients + lattice[(left + bottom) & 255];
			first = distanceX * gradientsX[gradient] + (distanceY - 1) * gradientsY[gradient];
			gradient = gradients + lattice[(right + bottom) & 255];
			second = (distanceX - 1) * gradientsX[gradient] + (distanceY - 1) * gradientsY[gradient];
			var lower = first + weight * (second - first);

			var noise = upper + rowWeights[row] * (lower - upper);
			sum += (fractal ? noise : Math.abs(noise)) * part;
			part *= 0.5;
		}

		var color = Math.floor(fractal ? sum * 127.5 + 127.75 : sum * 255 + 0.5);
		return color < 0 ? 0 : (color > 255 ? 255 : color);
	}

	private function setCells(size:Int, base:Float, stitch:Bool, offsets:Array<Point>, vertical:Bool, cells:Vector<Int>, distances:Vector<Float>,
			weights:Vector<Float>):Void
	{
		var frequency = base == 0 ? 0 : 1 / Math.abs(base);

		// How many cells there are until the first one comes again
		var wrap = 0.0;

		if (stitch && frequency != 0)
		{
			var low = Math.ffloor(size * frequency) / size;
			var high = Math.fceil(size * frequency) / size;
			frequency = low != 0 && frequency / low < high / frequency ? low : high;
			wrap = Math.fround(size * frequency);
		}

		var index = 0;

		for (octave in 0...octaves)
		{
			var point = offsets != null && octave < offsets.length ? offsets[octave] : null;
			var offset = point == null ? 0 : (vertical ? point.y : point.x);

			for (i in 0...size)
			{
				var position = (i + offset) * frequency;
				var cell = Math.ffloor(position);
				var distance = position - cell;
				var next = cell + 1;

				if (wrap != 0)
				{
					if (cell >= wrap) cell -= wrap;
					if (next >= wrap) next -= wrap;
				}

				cells[index * 2] = Std.int(cell - 256 * Math.ffloor(cell / 256));
				cells[index * 2 + 1] = Std.int(next - 256 * Math.ffloor(next / 256));
				distances[index] = distance;
				weights[index] = distance * distance * (3 - 2 * distance);
				index++;
			}

			frequency *= 2;
			wrap *= 2;
		}
	}
}
#end
