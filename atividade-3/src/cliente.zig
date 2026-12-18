const std = @import("std");

pub fn main() !void {
    const address = try std.net.Address.parseIp4("127.0.0.1", 8080);
    const stream = try std.net.tcpConnectToAddress(address);
    defer stream.close();

    const mensagem = "Ola via Socket TCP em Zig!";
    _ = try stream.write(mensagem);

    var buf: [256]u8 = undefined;
    const bytes_read = try stream.read(&buf);
    std.debug.print("Resposta do servidor: {s}\n", .{buf[0..bytes_read]});
}
