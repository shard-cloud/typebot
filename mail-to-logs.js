// A mail server for this container only, used while no SMTP_HOST is set: it accepts
// Typebot's messages, delivers nothing and prints the login codes in the logs.
const net = require("node:net");

const server = net.createServer((socket) => {
  let buffer = "";
  let isMessage = false;
  let recipient = "";
  const reply = (line) => socket.write(`${line}\r\n`);

  socket.setEncoding("utf8");
  socket.on("error", () => {});
  reply("220 localhost");
  socket.on("data", (chunk) => {
    buffer += chunk;
    for (;;) {
      const end = buffer.indexOf(isMessage ? "\r\n.\r\n" : "\r\n");
      if (end === -1) return;
      const text = buffer.slice(0, end);
      buffer = buffer.slice(end + (isMessage ? 5 : 2));
      if (isMessage) {
        isMessage = false;
        // The sign-in link carries the code. Undo the message's line wrapping first.
        const code = text.replace(/=\r\n/g, "").match(/token=(?:3D)?(\d{6})/)?.[1];
        console.log(
          code
            ? `Typebot login code for ${recipient}: ${code}`
            : `Email to ${recipient} not sent: no SMTP_HOST is set.`,
        );
        reply("250 OK");
      } else if (/^RCPT TO:/i.test(text)) {
        recipient = text.match(/<(.*)>/)?.[1] ?? "";
        reply("250 OK");
      } else if (/^DATA/i.test(text)) {
        isMessage = true;
        reply("354 Go on");
      } else if (/^QUIT/i.test(text)) {
        reply("221 Bye");
        socket.end();
      } else reply("250 OK");
    }
  });
});
server.listen(2525, "127.0.0.1");
