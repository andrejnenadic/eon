const std = @import("std");
const Io = std.Io;

const Lexer = @import("./lexer.zig").Lexer;

pub fn main(init: std.process.Init) !void {
    var it = init.minimal.args.iterate();
    const exe_path = it.next() orelse return;
    const file_path = it.next() orelse {
        std.debug.print("Usage: {s} {{file_path}}\n", .{exe_path});
        return;
    };

    var source_buf: []u8 = try std.heap.page_allocator.alloc(u8, 1024 * 512);
    var source = try Io.Dir.cwd().readFile(init.io, file_path, source_buf);
    source_buf[source.len] = 0; // sentinel

    std.log.debug("=== Tokens found within {s}: ===", .{file_path});

    var lexer = Lexer.init(@ptrCast(source));
    var token = lexer.next();
    while (token.tag != .eof) : (token = lexer.next()) {
        std.log.debug("{s} --> {s}", .{ @tagName(token.tag), source[token.loc.start..token.loc.end] });
    }
}
