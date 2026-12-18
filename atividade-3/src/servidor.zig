const std = @import("std");

pub fn main() !void {
    const address = try std.net.Address.parseIp4("0.0.0.0", 8080);
    var server = try address.listen(.{ .reuse_address = true });
    defer server.deinit();

    std.debug.print("Servidor aguardando conexao na porta 8080...\n", .{});
    const conn = try server.accept();
    defer conn.stream.close();

    var buf: [256]u8 = undefined;
    const bytes_read = try conn.stream.read(&buf);
    std.debug.print("Recebido do cliente: {s}\n", .{buf[0..bytes_read]});

    const resposta = "Mensagem recebida pelo servidor Zig!";
    _ = try conn.stream.write(resposta);
}
