const std = @import("std");

pub const Token = struct {
    tag: Tag,
    loc: Loc,

    pub const keywords = std.StaticStringMap(Tag).initComptime(.{
        .{ "const", .keyword_const },
        .{ "var", .keyword_var },
        .{ "fn", .keyword_fn },
        .{ "pub", .keyword_pub },
        .{ "import", .keyword_import },
        .{ "return", .keyword_return },
        .{ "if", .keyword_if },
        .{ "else", .keyword_else },
        .{ "switch", .keyword_switch },
        .{ "while", .keyword_while },
        .{ "break", .keyword_break },
        .{ "continue", .keyword_continue },
        .{ "as", .keyword_as },
        .{ "is", .keyword_is },
        .{ "defer", .keyword_defer },
        .{ "discard", .keyword_discard },
        .{ "struct", .keyword_struct },
        .{ "enum", .keyword_enum },
        .{ "unreachable", .keyword_unreachable },
        .{ "test", .keyword_test },
    });

    pub fn getKeyword(bytes: []const u8) ?Tag {
        return keywords.get(bytes);
    }

    pub const Loc = struct {
        start: usize,
        end: usize,
    };

    pub const Tag = enum {
        invalid,
        eof,
        number_literal,
        identifier,

        keyword_const,
        keyword_var,
        keyword_fn,
        keyword_pub,
        keyword_import,
        keyword_return,
        keyword_if,
        keyword_else,
        keyword_switch,
        keyword_while,
        keyword_break,
        keyword_continue,
        keyword_as,
        keyword_is,
        keyword_defer,
        keyword_discard,
        keyword_struct,
        keyword_enum,
        keyword_unreachable,
        keyword_test,
    };
};

pub const Lexer = struct {
    buffer: [:0]const u8,
    index: usize,

    pub fn init(buffer: [:0]const u8) Lexer {
        return .{
            .buffer = buffer,
            .index = 0,
        };
    }

    const State = enum {
        invalid,
        start,
        int,
        int_exponent,
        int_period,
        float,
        float_exponent,
        identifier,
        let_me_use_else, // todo: remove
    };

    pub fn next(self: *Lexer) Token {
        var result: Token = .{
            .tag = undefined,
            .loc = .{
                .start = self.index,
                .end = undefined,
            },
        };

        state: switch (State.start) {
            .start => switch (self.buffer[self.index]) {
                0 => { // eof or invalid
                    if (self.index == self.buffer.len) {
                        return .{
                            .tag = .eof,
                            .loc = .{
                                .start = self.index,
                                .end = self.index,
                            },
                        };
                    } else {
                        continue :state .invalid;
                    }
                },
                ' ', '\n', '\t', '\r' => { // ignore whitespace
                    self.index += 1;
                    result.loc.start = self.index;
                    continue :state .start;
                },
                '0'...'9' => { // start of a number
                    result.tag = .number_literal;
                    self.index += 1;
                    continue :state .int;
                },
                'a'...'z', 'A'...'Z', '_' => {
                    result.tag = .identifier;
                    continue :state .identifier;
                },
                else => continue :state .invalid,
            },

            .invalid => { // everything until LF or EOF is invalid
                self.index += 1;
                switch (self.buffer[self.index]) {
                    0 => if (self.index == self.buffer.len) {
                        result.tag = .invalid;
                    } else {
                        continue :state .invalid;
                    },
                    '\n' => result.tag = .invalid,
                    else => continue :state .invalid,
                }
            },

            .int => switch (self.buffer[self.index]) {
                '.' => continue :state .int_period,
                '_', 'a'...'d', 'f'...'z', 'A'...'D', 'F'...'Z', '0'...'9' => {
                    self.index += 1;
                    continue :state .int;
                },
                'e', 'E' => {
                    continue :state .int_exponent;
                },
                else => {},
            },

            .int_exponent => {
                self.index += 1;
                switch (self.buffer[self.index]) {
                    '-', '+' => {
                        self.index += 1;
                        continue :state .float;
                    },
                    else => continue :state .int,
                }
            },

            .int_period => {
                self.index += 1;
                switch (self.buffer[self.index]) {
                    '_', 'a'...'d', 'f'...'z', 'A'...'D', 'F'...'Z', '0'...'9' => {
                        self.index += 1;
                        continue :state .float;
                    },
                    'e', 'E' => {
                        continue :state .float_exponent;
                    },
                    else => self.index -= 1,
                }
            },

            .float => switch (self.buffer[self.index]) {
                '_', 'a'...'d', 'f'...'z', 'A'...'D', 'F'...'Z', '0'...'9' => {
                    self.index += 1;
                    continue :state .float;
                },
                'e', 'E' => {
                    continue :state .float_exponent;
                },
                else => {},
            },

            .float_exponent => {
                self.index += 1;
                switch (self.buffer[self.index]) {
                    '-', '+' => {
                        self.index += 1;
                        continue :state .float;
                    },
                    else => continue :state .float,
                }
            },

            .identifier => {
                self.index += 1;
                switch (self.buffer[self.index]) {
                    'a'...'z', 'A'...'Z', '_', '0'...'9' => continue :state .identifier,
                    else => {
                        const ident = self.buffer[result.loc.start..self.index];
                        if (Token.getKeyword(ident)) |tag| { // if identifier is a keyword change its tag
                            result.tag = tag;
                        }
                    },
                }
            },

            else => continue :state .invalid,
        }

        result.loc.end = self.index;
        return result;
    }
};
