#!/usr/bin/env perl
# Update relative links in the Markdown files of a wiki after files moved.
# Change only addresses that named an existing file, and only when they no longer do.
# Print "updated <file>" for each changed file.
# Called by mv.sh after the move. The root is absolute, the other paths are relative to it.
#   update_links.pl <wiki root> <old path> <new path> [<old path> <new path> ...]

use strict;
use warnings;
use File::Find;

my ($root, @pairs) = @ARGV;
die "usage: update_links.pl <wiki root> <old path> <new path> ...\n" unless defined $root && @pairs && @pairs % 2 == 0;

# Full paths from here on: a page may also link to files outside the wiki.
my @moves;
push @moves, [map { "$root/$_" } splice @pairs, 0, 2] while @pairs;

sub moved {
  my ($path, $source, $target) = @_;
  for my $move (@moves) {
    my ($old, $new) = @$move[$source, $target];
    return $new . substr($path, length $old) if $path eq $old || index($path, "$old/") == 0;
  }
  return $path;
}
sub new_path { moved($_[0], 0, 1) }
sub old_path { moved($_[0], 1, 0) }

# Links in Wikindie may leave out .md.
sub is_there { my ($path) = @_; return -e $path || -e "$path.md" }

sub folder { my ($path) = @_; return $path =~ m{^(.*)/} ? $1 : '' }

sub join_path {
  my ($folder, $path) = @_;
  my @parts = split m{/}, $folder;
  for my $part (split m{/}, $path) {
    next if $part eq '' || $part eq '.';
    if ($part ne '..') { push @parts, $part }
    elsif (@parts) { pop @parts }
    else { return undef }
  }
  return @parts ? join '/', @parts : undef;
}

sub relative {
  my ($folder, $path) = @_;
  my @from = split m{/}, $folder;
  my @to = split m{/}, $path;
  while (@from && @to > 1 && $from[0] eq $to[0]) { shift @from; shift @to }
  s/([\x00-\x20"#%()<>?\\\x7f])/sprintf '%%%02X', ord $1/ge for @to;
  return join '/', (@from ? ('..') x @from : ('.')), @to;
}

# Folders a link may be relative to. Wikindie reads page links in a section from the folder of its page.
sub bases {
  my ($file, $owner_is_index) = @_;
  my @bases = (folder($file));
  push @bases, $owner_is_index ? $1 : folder($1) if $file =~ m{^(.+?)/_sections/};
  return @bases;
}

my ($file, @old_bases, @new_bases);

sub address {
  my ($address) = @_;
  my ($open, $url, $close) = $address =~ /^(<)(.*)(>)$/s ? ($1, $2, $3) : ('', $address, '');
  return $address if $url eq '' || $url =~ m{^(?:[a-z][a-z0-9+.-]*:|[/\\#?])}i;
  my ($path, $suffix) = $url =~ /^([^?#]*)(.*)$/s;
  $path =~ s/\\([!-\/:-@\[-`{-~])/$1/g;
  $path =~ s/%([0-9a-f]{2})/chr hex $1/gei;
  for my $i (0 .. $#old_bases) {
    my $old = join_path($old_bases[$i], $path);
    next unless defined $old;
    my $new = new_path($old);
    next unless is_there($new);
    my $now = join_path($new_bases[$i], $path);
    return $address if defined $now && $now eq $new;
    my $next = relative($new_bases[$i], $new);
    $next .= '/' if $path =~ m{/$};
    return "$open$next$suffix$close";
  }
  return $address;
}

# [[Page/Path|label]] counts from the wiki root and has no .md.
sub wiki_link {
  my ($path) = @_;
  my $old = "$root/$path";
  my $new = new_path($old);
  return $new ne $old && is_there($new) ? substr($new, length($root) + 1) : $path;
}

my $destination = qr/<[^<>\n]*>|(?:\\.|\((?:\\.|[^()\\\s])*\)|[^\s()\\<])(?:\\.|\((?:\\.|[^()\\\s])*\)|[^\s()\\])*/;

sub update {
  my ($text) = @_;
  $text =~ s{
      (?<code> ^[\ \t>]*(?:[-*+]\ +)?(?<fence>`{3,}|~{3,})[^\n]*\n (?:.*?^[\ \t>]*\k<fence>[`~]*[\ \t]*$ | .*\z)
             | (?<!`)(?<ticks>`+)(?!`)(?:(?!\n[\ \t]*\n).)*?(?<!`)\k<ticks>(?!`) )
    | (?<before> \]\(\s* | ^[\ \t>]*\[(?:\\.|[^\]\\\n])+\]:[\ \t]* ) (?<url>$destination)
    | (?<attribute> \b(?:src|href)\s*=\s*(?<quote>["']) ) (?<value>[^"'\n]*) (?=\k<quote>)
    | \[\[ (?<page>[^\]\|\#\n]+)
  }{
    my %m = %+;
    my $all = $&;
    defined $m{code} ? $all
      : defined $m{url} ? $m{before} . address($m{url})
      : defined $m{attribute} ? $m{attribute} . address($m{value})
      : '[[' . wiki_link($m{page});
  }gexsm;
  return $text;
}

my @files;
find({
  no_chdir => 1,
  preprocess => sub { grep { !/^\./ || $_ eq '.' } @_ },
  wanted => sub { push @files, $_ if /\.md$/ && -f $_ && !-l $_ },
}, $root);

my $failed = 0;
for (sort @files) {
  $file = $_;
  my $before = old_path($file);
  my $owner = $file =~ m{^(.+?)/_sections/} ? $1 : '';
  my $index = -e "$owner/_Index.md";
  @new_bases = bases($file, $index);
  @old_bases = bases($before, $index);
  my $text = do { local $/; open my $in, '<:raw', $file or do { warn "cannot read $file: $!\n"; $failed = 1; next }; <$in> } // '';
  my $next = update($text);
  next if $next eq $text;
  if (open my $out, '>:raw', $file) {
    print $out $next;
    close $out or do { warn "cannot write $file: $!\n"; $failed = 1; next };
    print 'updated ', substr($file, length($root) + 1), "\n";
  } else {
    warn "cannot write $file: $!\n";
    $failed = 1;
  }
}
exit $failed;
