#!/bin/bash
# Regression checks for the ply-24 trapdoor rule.

error()
{
  echo "trapdoor testing failed on line $1"
  exit 1
}
trap 'error ${LINENO}' ERR

cd "$(dirname "$0")/../src"

cat << EOF > trapdoor-perft.exp
  set timeout 10
  lassign \$argv fen nodes
  spawn ./stockfish
  send "position fen \$fen\n"
  send "go perft 1\n"
  expect "Nodes searched: \$nodes" {} timeout {exit 1}
  send "d\n"
  expect "Fen: \$fen" {} timeout {exit 1}
  send "quit\n"
  expect eof
EOF

cat << EOF > trapdoor-terminal.exp
  set timeout 10
  lassign \$argv command score
  spawn ./stockfish
  send "\$command\n"
  send "go depth 1\n"
  expect "info depth 0 score \$score" {} timeout {exit 1}
  expect "bestmove 0000" {} timeout {exit 1}
  send "quit\n"
  expect eof
EOF

# The hidden rook must not check the king or move, but remains in the FEN.
expect trapdoor-perft.exp "8/8/3k4/8/r3K3/8/8/8 w - - 0 13" 6 > /dev/null
expect trapdoor-perft.exp "8/8/3k4/8/r3K3/8/8/8 b - - 0 13" 6 > /dev/null

# King moves to active trapdoor squares are forbidden.
expect trapdoor-perft.exp "8/8/4k3/8/8/8/1K6/8 w - - 0 13" 3 > /dev/null

# Promotions onto rank 8 are also forbidden after activation.
expect trapdoor-perft.exp "8/1P6/4k3/8/4K3/8/8/8 w - - 0 13" 5 > /dev/null

# Ply 23 can enter a trapdoor; perft makes and unmakes those ply-24 states.
expect trapdoor-perft.exp "4k3/8/8/8/4K3/8/8/8 b - - 0 12" 5 > /dev/null

# A promotion into a trapdoor on the activation move is masked without a bad cache index.
expect trapdoor-perft.exp "4k3/8/8/8/4K3/8/1p6/8 b - - 0 12" 9 > /dev/null

# A FEN at ply 24 is terminal if one king is hidden; two hidden kings draw.
expect trapdoor-terminal.exp "position fen 4k3/8/8/8/4K3/8/8/8 w - - 0 13" "mate 0" > /dev/null
expect trapdoor-terminal.exp "position fen 4k3/8/8/8/8/8/8/4K3 w - - 0 13" "cp 0" > /dev/null

# A move on ply 23 may enter a trapdoor and end the game at ply 24.
expect trapdoor-terminal.exp "position fen 4k3/8/8/8/4K3/8/8/8 b - - 0 12 moves e8f8" "mate 0" > /dev/null

rm trapdoor-perft.exp trapdoor-terminal.exp

echo "trapdoor testing OK"
